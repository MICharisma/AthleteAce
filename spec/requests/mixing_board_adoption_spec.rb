# frozen_string_literal: true

require "rails_helper"

RSpec.describe "MixingBoard adoption in AthleteAce", type: :request do
  let(:author) { create(:ace) }
  let(:reporter) { create(:ace) }
  let(:moderator) { create(:ace, moderator: true) }
  let(:admin) { create(:ace, :admin) }

  it "populates MixingBoard columns on MixingBoard::Decision and emits transactional signals" do
    quest = create(:quest, created_by: author, moderation_status: "pending")

    MixingBoard::Review.call(
      record: quest,
      actor: moderator,
      action: "approve",
      revision: quest.moderation_revision,
      status: "pending"
    )

    decision = quest.moderation_decisions.order(:created_at, :id).last
    expect(decision.actor_type).to eq("Ace")
    expect(decision.actor_kind).to eq("human")
    expect(decision.disposition).to eq("clean_approve")
    expect(decision.severity).to eq("none")

    expect(MixingBoard::Signal.where(decision_id: decision.id, actor: author, role: "author", signal_kind: "author_approved_clean")).to exist
    expect(MixingBoard::Signal.where(decision_id: decision.id, actor: moderator, role: "reviewer", signal_kind: "reviewer_decision_recorded")).to exist
  end

  it "supports universal reporting and triage for Quest, Playbooks, Rating, and Ace while blocking unregistered types" do
    quest = create(:quest, created_by: author)
    MixingBoard::Review.call(record: quest, actor: moderator, action: "approve", revision: quest.moderation_revision, status: "pending")
    list = TierLists::List.create!(name: "Top Guards", owner: author, privacy: :published)
    spectrum = create(:spectrum, created_by: admin, moderation_status: "approved")
    player = create(:player)
    rating = RatingService.replace(ace: author, rated: player, spectrum_id: spectrum.id, value: 150, notes: "Strong finisher")

    sign_in reporter

    post content_reports_path, params: { subject_type: "UnknownModel", subject_id: quest.id, reason: "Spam" }, as: :json
    expect(response).to have_http_status(:unprocessable_content)

    [
      [ "Quest", quest.id ],
      [ "TierLists::List", list.id ],
      [ "Rating", rating.id ],
      [ "Ace", author.id ]
    ].each do |subject_type, subject_id|
      post content_reports_path, params: { subject_type: subject_type, subject_id: subject_id, reason: "Spam", note: "Needs look" }, as: :json
      expect(response).to have_http_status(:created)
    end

    sign_out reporter
    sign_in moderator

    get moderate_content_reports_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Top Guards")

    list_report = MixingBoard::Report.open.find_by!(subject: list)
    patch moderate_content_report_path(subject_type: "TierLists::List", id: list.id),
      params: { report_action: "keep", last_report_id: list_report.id, internal_reason: "Acceptable playbook" }, as: :json
    expect(response).to have_http_status(:ok)
    expect(list_report.reload.resolution).to eq("kept_live")
    expect(MixingBoard::Signal.where(subject: list, actor: reporter, role: "reporter", signal_kind: "reporter_good_faith_kept")).to exist

    quest_report = MixingBoard::Report.open.find_by!(subject: quest)
    patch moderate_content_report_path(subject_type: "Quest", id: quest.id),
      params: { report_action: "hide", revision: quest.moderation_revision, last_report_id: quest_report.id, internal_reason: "Policy violation" }, as: :json
    expect(response).to have_http_status(:ok)
    expect(quest.reload.moderation_status).to eq("hidden")
    expect(quest_report.reload.resolution).to eq("hidden")
    expect(MixingBoard::Signal.where(subject: quest, actor: author, role: "author", signal_kind: "author_hidden_policy")).to exist
  end

  it "blocks muted Aces from Playbooks, Rating#notes, and display_name edits, and caps Rating#notes length" do
    spectrum = create(:spectrum, created_by: admin, moderation_status: "approved")
    player = create(:player)

    rating = Rating.new(ace: author, rated: player, spectrum: spectrum, value: 100, notes: "x" * 2001)
    expect(rating).not_to be_valid
    expect(rating.errors[:notes]).to be_present

    Moderation::PostingAction.call(
      ace: author,
      actor: moderator,
      kind: "mute",
      attributes: { request_key: SecureRandom.uuid, reason: "Spam", duration_hours: 24 }
    )

    sign_in author

    # Rating#notes blocked while numeric-only rating still works
    post main_app.player_ratings_path(player), params: { rating: { spectrum_id: spectrum.id, value: 200, notes: "Sneaky spam" } }
    expect(response).to have_http_status(:forbidden)

    post main_app.player_ratings_path(player), params: { rating: { spectrum_id: spectrum.id, value: 200 } }
    expect(response).to redirect_to(main_app.player_path(player))

    # display_name change blocked while muted
    patch main_app.profile_path, params: { ace: { display_name: "Abusive Name" } }
    expect(response).to have_http_status(:forbidden)
    expect(author.reload.display_name).not_to eq("Abusive Name")

    # Playbook writes blocked while read access remains intact
    get tier_lists.lists_path
    expect(response).to have_http_status(:ok)

    post tier_lists.lists_path, params: { list: { name: "Muted Playbook" } }
    expect(response).to have_http_status(:forbidden)
  end

  it "renders prominent type badges and admin_display fields across moderation and content reports" do
    quest = create(:quest, created_by: author, name: "Clutch Scorers", description: "Late-game closers")
    player = create(:player)
    buy_credit(author)
    shout_out = submit_credit(ace: author, target: player, message: "Big bucket down the stretch", bid: 125)

    sign_in moderator

    get moderation_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("mb-card-link", "Approve", "shout-out-card", "Big bucket down the stretch")
    expect(response.body).not_to include(%(aria-label="Review ))

    get moderation_item_path(type: "Quest", id: quest.id)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("mb-type-badge", "Quest", "Quest submission", "Clutch Scorers", "mb-panel-header", %(value="next"))

    # Top-right Approve advances directly to the next submission, then to the queue when empty
    patch moderation_item_path(type: "Quest", id: quest.id),
      params: { decision: "approve", revision: quest.moderation_revision, status: "pending", return_to: "next" },
      headers: { "Accept" => "text/vnd.turbo-stream.html, text/html" }
    expect(response).to redirect_to(moderation_item_path(type: "ShoutOut", id: shout_out.id, queue_status: "pending", item_type: nil, page: 1))
    expect(quest.reload.moderation_status).to eq("approved")

    get moderation_item_path(type: "ShoutOut", id: shout_out.id)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("mb-type-badge", "Shout-Out", "shout-out-card", "Player: #{player.name}", "$1.25")
    expect(response.body).not_to include("target_id", "bid_cents")

    patch moderation_item_path(type: "ShoutOut", id: shout_out.id),
      params: { decision: "approve", revision: shout_out.moderation_revision, status: "pending", return_to: "next" },
      headers: { "Accept" => "text/vnd.turbo-stream.html, text/html" }
    expect(response).to redirect_to(moderation_path(queue_status: "pending", item_type: nil, page: 1))
    expect(shout_out.reload.moderation_status).to eq("approved")

    # Quick-approve from queue card via Turbo Stream removes row
    second_quest = create(:quest, created_by: author, name: "Bench Mob Boost")
    patch moderation_item_path(type: "Quest", id: second_quest.id),
      params: { decision: "approve", revision: second_quest.moderation_revision, status: "pending", return_to: "queue" },
      headers: { "Accept" => "text/vnd.turbo-stream.html" }
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/vnd.turbo-stream.html")
    expect(response.body).to include(%(action="remove" target="mixing_board_row_quest_#{second_quest.id}"))
    expect(second_quest.reload.moderation_status).to eq("approved")

    list = TierLists::List.create!(name: "Top Playmakers", owner: author, privacy: :published)
    spectrum = create(:spectrum, created_by: admin, moderation_status: "approved", name: "Playmaking")
    rating = Rating.create!(ace: author, rated: player, spectrum: spectrum, value: 300, notes: "Elite vision")
    MixingBoard::Report.create!(subject: list, reporter: admin, reason: "spam")
    MixingBoard::Report.create!(subject: rating, reporter: admin, reason: "spam")
    MixingBoard::Report.create!(subject: author, reporter: admin, reason: "impersonation")

    get moderate_content_reports_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Playbook", "Top Playmakers", "Rating", "Elite vision", "Ace", author.public_name)
    expect(response.body).not_to include(author.email) # Account email is admin-only (docs/admin-people.md)
  end
end
