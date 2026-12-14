require "rails_helper"

RSpec.describe "Moderation queue bulk and edit-and-approve actions", type: :request do
  let(:author) { create(:ace) }
  let(:reviewer) { create(:ace, role: "moderator") }

  def token_for(record)
    "#{record.class.name}:#{record.id}:#{record.moderation_revision}:#{record.moderation_status}"
  end

  describe "POST /moderate/bulk" do
    it "refuses non-reviewers" do
      quest = create(:quest, created_by: author)
      sign_in create(:ace)
      post bulk_moderation_path, params: { selected_items: [ token_for(quest) ], decision: "approve" }
      expect(response).to have_http_status(:forbidden)
      expect(quest.reload.moderation_status).to eq("pending")
    end

    it "bulk approves selected submissions and preserves queue filters" do
      first = create(:quest, created_by: author, name: "First batch quest")
      second = create(:quest, created_by: author, name: "Second batch quest")
      sign_in reviewer

      post bulk_moderation_path(queue_status: "pending", item_type: "Quest", page: 1), params: {
        selected_items: [ token_for(first), token_for(second) ],
        decision: "approve"
      }

      expect(response).to redirect_to(moderation_path(queue_status: "pending", item_type: "Quest", page: 1))
      expect([ first.reload, second.reload ].map(&:moderation_status)).to eq(%w[approved approved])
    end

    it "requires a reason when bulk rejecting and renders 422 on invalid submissions" do
      quest = create(:quest, created_by: author, name: "Needs reason")
      sign_in reviewer

      post bulk_moderation_path, params: {
        selected_items: [ token_for(quest) ],
        decision: "reject",
        reason: ""
      }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Give a reason when rejecting submissions.")
      expect(quest.reload.moderation_status).to eq("pending")
    end
  end

  describe "PATCH /moderate/:type/:id/edit_and_approve" do
    it "edits and approves a pending spectrum and records the edited decision" do
      spectrum = create(:spectrum, created_by: author, name: "Ball handling", low_label: "Loose", high_label: "Tigth")
      sign_in reviewer

      patch edit_and_approve_moderation_item_path(type: "Spectrum", id: spectrum.id), params: {
        revision: 1,
        status: "pending",
        proposal: { name: "Ball handling", description: "Control under pressure", low_label: "Loose", high_label: "Tight" },
        reason: "Corrected typo in high label"
      }

      expect(response).to redirect_to(moderation_item_path(type: "Spectrum", id: spectrum.id, queue_status: "pending", item_type: nil, page: 1))
      expect(spectrum.reload).to have_attributes(high_label: "Tight", moderation_status: "approved", moderation_revision: 2)
    end

    it "forbids editing paid shout-outs and hides the edit panel on review pages" do
      team = create(:team)
      buy_credit(author, amount: 500)
      shout_out = submit_credit(ace: author, target: team, message: "Keep immutable", bid: 150)
      sign_in reviewer

      get moderation_item_path(type: "ShoutOut", id: shout_out.id)
      expect(response.body).to include("Paid shout-out content is immutable during review.")
      expect(response.body).not_to include("Edit and approve")

      patch edit_and_approve_moderation_item_path(type: "ShoutOut", id: shout_out.id), params: {
        revision: 1,
        status: "pending",
        proposal: { message: "Tampered" }
      }
      expect(response).to have_http_status(:forbidden)
      expect(shout_out.reload.message).to eq("Keep immutable")
    end

    it "re-renders the open edit panel with validation errors when edits are invalid" do
      quest = create(:quest, created_by: author, name: "Valid name")
      sign_in reviewer

      patch edit_and_approve_moderation_item_path(type: "Quest", id: quest.id), params: {
        revision: 1,
        status: "pending",
        proposal: { name: "", description: "Updated description" }
      }

      expect(response).to have_http_status(:unprocessable_content)
      doc = Nokogiri::HTML(response.body)
      expect(doc.at_css("details.mb-inline-edit").has_attribute?("open")).to be(true)
      expect(doc.at_css(".account-errors").text).to include("Name can't be blank")
      expect(quest.reload.moderation_status).to eq("pending")
    end
  end

  describe "turnaround target badges" do
    it "marks pending items past their internal policy target and omits fresh or decided items" do
      overdue_quest = create(:quest, created_by: author, name: "Overdue quest", created_at: 49.hours.ago)
      fresh_quest = create(:quest, created_by: author, name: "Fresh quest", created_at: 2.hours.ago)
      team = create(:team)
      buy_credit(author, amount: 500)
      overdue_shout_out = submit_credit(ace: author, target: team, message: "Overdue shout-out", bid: 100)
      overdue_shout_out.update_column(:created_at, 25.hours.ago)
      sign_in reviewer

      get moderation_path
      doc = Nokogiri::HTML(response.body)
      expect(doc.at_css("#mixing_board_row_quest_#{overdue_quest.id} .moderation-overdue-badge").text).to eq("Past 48h target")
      expect(doc.at_css("#mixing_board_row_quest_#{fresh_quest.id} .moderation-overdue-badge")).to be_nil
      expect(doc.at_css("#mixing_board_row_shoutout_#{overdue_shout_out.id} .moderation-overdue-badge").text).to eq("Past 24h target")

      get moderation_item_path(type: "Quest", id: overdue_quest.id)
      expect(Nokogiri::HTML(response.body).at_css(".moderation-overdue-badge").text).to eq("Past 48h target")
    end
  end
end
