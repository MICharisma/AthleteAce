require "rails_helper"

RSpec.describe "Playbook review", type: :request do
  let(:author) { create(:ace) }
  let(:reviewer) { create(:ace, role: "moderator") }

  it "keeps a submission private until a different moderator approves both the list and its contents" do
    sign_in author
    post "/playbooks", params: { list: { name: "Late game rotations", privacy: "published" } }
    list = TierLists::List.find_by!(owner: author)
    expect(list).to be_unreviewed
    post "/playbooks/#{list.slug}/listed_items", params: { listed_item: { designation: "Fourth quarter", privacy: "published" } }
    item = list.listed_items.sole
    expect(item).to be_unreviewed
    get "/playbooks/#{list.slug}"
    expect(response.body).to include("Fourth quarter")

    sign_out author
    get "/playbooks"
    expect(response.body).not_to include(list.name)
    ["", "/tree", "/random", "/top", "/bottom", "/present", "/listed_items"].each do |suffix|
      get "/playbooks/#{list.slug}#{suffix}"
      expect(response).to have_http_status(:not_found)
    end
    get "/playbooks/listed_items/#{item.id}.json"
    expect(response).to have_http_status(:not_found)

    sign_in reviewer
    get "/moderate"
    expect(response.body).to include(list.name, item.designation)
    [list, item].each do |record|
      get "/moderate/#{record.class.name}/#{record.id}"
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Approve")
    end
    patch "/moderate/#{list.class.name}/#{list.id}",
      params: { decision: "approve", revision: 1, status: list.privacy }
    expect(list.reload).to be_published
    sign_out reviewer
    get "/playbooks/#{list.slug}"
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include(item.designation)
    sign_in reviewer
    post "/moderate/bulk", params: { decision: "approve", selected_items: [MixingBoard::BulkReview.selection_token(item)] }
    expect(item.reload).to be_published
    expect(MixingBoard::Decision.where(subject: item, actor: reviewer, action: "approve")).to exist
    sign_out reviewer
    get "/playbooks/#{list.slug}"
    expect(response.body).to include(item.designation)

    sign_in author
    patch "/playbooks/listed_items/#{item.id}", params: { listed_item: { expression: "Second unit" } }
    expect(item.reload).to be_unreviewed
    patch "/playbooks/#{list.slug}", params: { list: { description: "Defensive subs", privacy: "published" } }
    expect(list.reload).to be_unreviewed
  end

  it "submits builder lists and nested links independently" do
    sign_in author
    child = TierLists::List.create!(owner: author, name: "Overtime", privacy: :published)
    post "/playbooks/builder/lists", params: { name: "Playoff rotation" }, as: :json
    expect(response).to have_http_status(:created)
    list = TierLists::List.find_by!(name: "Playoff rotation")
    expect(list).to be_unreviewed
    post "/playbooks/builder/items", params: { list_id: list.id, content_type: "TierLists::List", content_id: child.id }, as: :json
    expect(response).to have_http_status(:created)
    expect(list.listed_items.sole).to be_unreviewed
  end

  it "filters every public preview, nested tree and item endpoint by both parent and child visibility" do
    list = TierLists::List.create!(owner: author, name: "NBA rivalries", privacy: :published)
    child = TierLists::List.create!(owner: author, name: "Western conference", privacy: :unreviewed)
    link = list.add_sublist(child, privacy: :published)
    item = list.listed_items.create!(designation: "Pending analysis", privacy: :unreviewed)
    nested = child.listed_items.create!(designation: "Early draft", privacy: :published)
    expect(TierLists::ListedItem.visible_to(nil)).not_to include(item, nested, link)
    ["", "/tree", "/top", "/random", "/bottom", "/present", "/listed_items", ".json"].each do |suffix|
      get "/playbooks/#{list.slug}#{suffix}"
      expect(response).to have_http_status(:ok)
      [item.designation, child.name, nested.designation].each { |text| expect(response.body).not_to include(text) }
    end
    get "/playbooks"
    expect(response.body).not_to include(item.designation)
    [item, nested, link].each do |record|
      get "/playbooks/listed_items/#{record.id}.json"
      expect(response).to have_http_status(:not_found)
    end
  end

  it "requires a fresh review when the author edits pending content" do
    list = TierLists::List.create!(name: "Summer rotation", owner: author, privacy: :unreviewed)
    previous_revision = list.moderation_revision
    list.update!(description: "New selection")
    sign_in reviewer
    patch moderation_item_path(type: list.class.name, id: list.id),
      params: { decision: "approve", revision: previous_revision, status: "unreviewed" }
    expect(response).to have_http_status(:conflict)
    expect(list.reload).to be_unreviewed
  end

  it "prevents self-review, draft approval, and stale decisions and preserves secret visibility" do
    own = TierLists::List.create!(name: "My picks", owner: reviewer, privacy: :unreviewed)
    entry = own.listed_items.create!(designation: "My own pick", privacy: :unreviewed)
    draft = TierLists::List.create!(name: "Weekend draft", owner: author, privacy: :draft)
    secret = TierLists::List.create!(name: "Surprise picks", owner: author, privacy: :unreviewed_secret)
    draft_item = draft.listed_items.create!(designation: "Private note", privacy: :unreviewed)
    sign_in reviewer
    get "/moderate"
    [own.name, entry.designation, draft.name, draft_item.designation].each { |text| expect(response.body).not_to include(text) }
    [own, entry].each do |record|
      patch moderation_item_path(type: record.class.name, id: record.id),
        params: { decision: "approve", revision: 1, status: record.privacy }
      expect(response).to have_http_status(:forbidden)
    end
    patch moderation_item_path(type: draft_item.class.name, id: draft_item.id),
      params: { decision: "approve", revision: 1, status: draft_item.privacy }
    expect(response).to have_http_status(:not_found)
    expect(draft_item.reload).to be_unreviewed
    patch moderation_item_path(type: draft.class.name, id: draft.id),
      params: { decision: "approve", revision: 1, status: draft.privacy }
    expect(draft.reload).to be_draft
    patch moderation_item_path(type: secret.class.name, id: secret.id),
      params: { decision: "approve", revision: 1, status: secret.privacy }
    expect(secret.reload).to be_secret
    patch moderation_item_path(type: secret.class.name, id: secret.id),
      params: { decision: "reject", revision: 1, status: "unreviewed_secret", reason: "Previous version" }
    expect(response).to have_http_status(:conflict)
    expect(secret.reload).to be_secret
  end
end
