# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Playbook suggestions", type: :request do
  let(:owner) { create(:ace) }
  let(:fan) { create(:ace, username: "casey_hoops") }
  let(:moderator) { create(:ace, role: "moderator") }
  let(:playbook) { TierLists::List.create!(name: "Clutch shooters", owner: owner, privacy: :published, mode: :numbered) }
  let!(:first) { playbook.listed_items.create!(designation: "Reggie Miler", expression: "Pacers", privacy: :published) }
  let!(:second) { playbook.listed_items.create!(designation: "Ray Allen", privacy: :published) }

  # Loads a page first because a session that begins on a 404 is never saved.
  def as(ace)
    sign_in ace
    get tier_lists.lists_path
    yield
  ensure
    sign_out ace
  end

  def suggest(attributes, list: playbook, **params)
    post tier_lists.list_suggestions_path(list, **params), params: { suggestion: attributes }
  end

  def waiting(**attributes)
    playbook.suggestions.create!(suggester: fan, designation: "Robert Horry", **attributes)
  end

  def positions
    playbook.listed_items.remaining.ordered.pluck(:designation, :ordering)
  end

  it "keeps a new item off the playbook until its owner accepts it, then sends it to review" do
    as fan do
      get tier_lists.list_path(playbook)
      expect(response.parsed_body.at_css("a[href='#{tier_lists.new_list_suggestion_path(playbook)}']")).to be_present
      get tier_lists.new_list_suggestion_path(playbook)
      expect(response.parsed_body.text).to include("They'll see it came from @casey_hoops.")

      suggest({ designation: "  Robert Horry ", expression: "Seven rings" })
      expect(response).to redirect_to(tier_lists.list_path(playbook))
      expect(positions.map(&:first)).to eq([ "Reggie Miler", "Ray Allen" ])
      get tier_lists.list_path(playbook)
      expect(response.parsed_body.css(".tier-suggestion").text).to include("Waiting", "Robert Horry")
    end

    as owner do
      get tier_lists.mine_index_path
      expect(response.parsed_body.css("a").map { it.text.strip }).to include("Suggestions (1)", "1 suggestion")
      get tier_lists.list_path(playbook)
      expect(response.parsed_body.at_css("#tier-suggestions").text).to include("Robert Horry", "Seven rings", "from @casey_hoops")

      patch tier_lists.accept_suggestion_path(playbook.suggestions.sole)
    end

    item = playbook.listed_items.find_by!(designation: "Robert Horry")
    expect(item).to be_unreviewed
    expect(MixingBoard::Queue.call(actor: moderator)).to include(item)
    as fan do
      get tier_lists.suggestions_path
      expect(response.parsed_body.css(".tier-suggestion").text).to include("Accepted", "Clutch shooters")
    end
  end

  it "gives an accepted item the next open position, and a declined one none" do
    accepted = waiting
    declined = waiting(designation: "Steve Kerr")
    playbook.listed_items.create!(designation: "Damian Lillard", privacy: :published)

    as owner do
      patch tier_lists.decline_suggestion_path(declined)
      expect(positions).to eq([ [ "Reggie Miler", 1 ], [ "Ray Allen", 2 ], [ "Damian Lillard", 3 ] ])
      2.times { patch tier_lists.accept_suggestion_path(accepted) }
    end

    expect(positions).to eq([ [ "Reggie Miler", 1 ], [ "Ray Allen", 2 ], [ "Damian Lillard", 3 ], [ "Robert Horry", 4 ] ])
    expect(declined.reload).to be_declined
  end

  it "applies an accepted edit to the original item, in its place" do
    as fan do
      get tier_lists.list_path(playbook)
      expect(response.parsed_body.at_css("a[aria-label='Suggest an edit to Reggie Miler']")).to be_present
      get tier_lists.new_list_suggestion_path(playbook, listed_item_id: first.id)
      expect(response.parsed_body.at_css("input[name='suggestion[designation]']")["value"]).to eq("Reggie Miler")
      suggest({ designation: "Reggie Miller", expression: "Pacers" }, listed_item_id: first.id)
    end

    as owner do
      get tier_lists.list_path(playbook)
      expect(response.parsed_body.css(".tier-suggestion-edits dd").map(&:text)).to eq([ "Reggie Miler", "Reggie Miller" ])
      patch tier_lists.accept_suggestion_path(playbook.suggestions.sole)
    end

    expect(positions).to eq([ [ "Reggie Miller", 1 ], [ "Ray Allen", 2 ] ])
    expect(first.reload).to be_unreviewed
  end

  it "refuses an edit to an item that has since come off the playbook" do
    edit = waiting(listed_item: first, designation: "Reggie Miller")
    first.apply_moderation_action!(:hide)

    as owner do
      get tier_lists.list_path(playbook)
      inbox = response.parsed_body.at_css("#tier-suggestions")
      expect(inbox.text).to include("no longer in the playbook")
      expect(inbox.css("button").map(&:text)).to eq([ "Decline" ])
      patch tier_lists.accept_suggestion_path(edit)
    end

    expect(edit.reload).to be_waiting
    expect(first.reload).to have_attributes(designation: "Reggie Miler", privacy: "removed")
  end

  it "takes no suggestions, on the page or the server, once the owner closes the playbook" do
    as owner do
      patch tier_lists.list_path(playbook), params: { list: { suggestions_open: "0" } }
    end
    expect(playbook.reload).to have_attributes(suggestions_open: false, privacy: "published")

    as fan do
      get tier_lists.list_path(playbook)
      expect(response.body).not_to include(tier_lists.new_list_suggestion_path(playbook))
      expect { suggest({ designation: "Robert Horry" }) }.not_to change(TierLists::Suggestion, :count)
      expect(response).to redirect_to(tier_lists.list_path(playbook))
      expect { suggest({ designation: "Reggie Miller" }, listed_item_id: first.id) }.not_to change(TierLists::Suggestion, :count)
      post tier_lists.list_suggestions_path(playbook), params: { content_type: "Team", content_id: create(:team).id }, as: :json
      expect(response).to have_http_status(:forbidden)
    end
  end

  it "asks a visitor to sign in, and gives the owner nothing to suggest" do
    get tier_lists.list_path(playbook)
    expect(response.body).to include("Sign in to suggest an item")
    expect(response.body).not_to include("Suggest an edit")
    expect { suggest({ designation: "Robert Horry" }) }.not_to change(TierLists::Suggestion, :count)
    expect(response).to redirect_to(new_ace_session_path)

    as owner do
      get tier_lists.list_path(playbook)
      expect(response.body).not_to include("Suggest an item", "Suggest an edit")
      expect { suggest({ designation: "Robert Horry" }) }.not_to change(TierLists::Suggestion, :count)
    end
  end

  it "lets only the owner decide and only the sender withdraw" do
    suggestion = waiting
    as fan do
      patch tier_lists.accept_suggestion_path(suggestion)
      expect(response).to have_http_status(:not_found)
    end
    as moderator do
      patch tier_lists.decline_suggestion_path(suggestion)
      expect(response).to have_http_status(:not_found)
      delete tier_lists.suggestion_path(suggestion)
      expect(response).to have_http_status(:not_found)
    end
    expect(suggestion.reload).to be_waiting

    as(fan) { delete tier_lists.suggestion_path(suggestion) }
    expect(TierLists::Suggestion.exists?(suggestion.id)).to be(false)
  end

  it "suggests a saved catalog record with its own name and link" do
    team = create(:team, territory: "Boston", mascot: "Celtics", abbreviation: "BOS")
    Engagements::Engagement.create!(actor: fan, engageable: team, kind: "bookmark")

    as fan do
      get tier_lists.new_list_suggestion_path(playbook)
      expect(response.parsed_body.at_css(".tier-tib")["aria-label"]).to eq("Suggest Boston Celtics")
      record = { content_type: "Team", content_id: team.id, suggestion: { designation: "Something else" } }
      post tier_lists.list_suggestions_path(playbook), params: record, as: :json
      expect(response).to have_http_status(:created)
      post tier_lists.list_suggestions_path(playbook), params: record, as: :json
      expect(response.parsed_body["error"]).to include("already in this playbook or waiting")
      get tier_lists.new_list_suggestion_path(playbook)
      expect(response.parsed_body.at_css(".tier-tib").key?("disabled")).to be(true)
    end
    as(owner) { patch tier_lists.accept_suggestion_path(playbook.suggestions.sole) }

    expect(playbook.listed_items.ordered.last).to have_attributes(content: team, designation: "Boston Celtics")
  end

  it "doesn't reveal or suggest edits to an item still waiting for review" do
    team = create(:team, territory: "Boston", mascot: "Celtics")
    pending = playbook.listed_items.create!(content: team, designation: "Boston Celtics", privacy: :unreviewed)

    as fan do
      get tier_lists.new_list_suggestion_path(playbook, listed_item_id: pending.id)
      expect(response).to have_http_status(:not_found)
      post tier_lists.list_suggestions_path(playbook), params: { content_type: "Team", content_id: team.id }, as: :json
      expect(response).to have_http_status(:created)
    end
    as(owner) { patch tier_lists.accept_suggestion_path(playbook.suggestions.sole) }

    expect(playbook.listed_items.where(content: team)).to contain_exactly(pending)
  end

  it "limits how many suggestions one person can leave waiting, and rejects empty ones" do
    TierLists::Suggestion::WAITING_LIMIT.times { |n| waiting(designation: "Shooter #{n}") }

    as fan do
      suggest({ designation: "One more" })
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("10 suggestions waiting on this playbook")
    end
    as create(:ace) do
      suggest({ designation: " " })
      expect(response.body).to include("Give the item a title.")
      suggest({ designation: "Ray Allen", expression: "" }, listed_item_id: second.id)
      expect(response.body).to include("Change something before you send it.")
    end
    expect(playbook.suggestions.count).to eq(10)
  end

  it "stops naming a playbook to its suggesters once it goes private" do
    waiting
    playbook.update!(name: "Trade targets", privacy: :secret)

    as fan do
      get tier_lists.suggestions_path
      expect(response.parsed_body.text).to include("Robert Horry", "A playbook that's no longer public")
      expect(response.body).not_to include("Trade targets", playbook.slug)
    end
  end

  it "goes away with its playbook" do
    waiting(listed_item: first, designation: "Reggie Miller")
    waiting
    expect { playbook.destroy! }.to change(TierLists::Suggestion, :count).by(-2)
  end
end
