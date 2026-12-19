require "rails_helper"

RSpec.describe "Formal moderation overturns UI" do
  let(:author) { create(:ace, username: "wrigley_wes", display_name: "Wes Miller") }
  let(:reviewer) { create(:ace, role: "moderator", username: "roster_rae", display_name: "Rae Carter") }
  let(:admin) { create(:ace, :admin, username: "admin_jordan", display_name: "Jordan Lee") }

  it "lets an admin formally overturn a rejected quest and traces it in decision history" do
    quest = create(:quest, created_by: author, name: "Walkoff trivia")
    MixingBoard::Review.call(
      record: quest,
      actor: reviewer,
      action: "reject",
      revision: 1,
      status: "pending",
      internal_reason: "Initial rejection"
    )

    sign_in admin
    visit moderation_item_path(type: "Quest", id: quest.id, queue_status: "rejected")

    within('section[aria-labelledby="formal-overturn-heading"]') do
      select "Overturn and approve", from: "Overturn outcome"
      fill_in "Overturn reason", with: "Question set is accurate."
      click_button "Record formal overturn"
    end

    expect(page).to have_content("Formal overturn recorded.")
    expect(page).to have_content(/overturns reject decision/i)
    expect(quest.reload).to be_approved

    visit moderation_log_path(decision_action: "overturn")
    expect(page).to have_content("Walkoff trivia")
    expect(page).to have_content("Overturns reject decision")
    expect(page).to have_content("Question set is accurate.")
  end

  it "keeps a refunded shout-out offline on formal overturn and guides the author to copy to draft" do
    buy_credit(author)
    shout_out = submit_credit(ace: author, target: create(:team), bid: 125)
    review_post(shout_out, action: "reject", reviewer: reviewer)

    sign_in admin
    visit moderation_item_path(type: "ShoutOut", id: shout_out.id, queue_status: "rejected")

    within('section[aria-labelledby="formal-overturn-heading"]') do
      select "Record formal overturn (keep refunded; author copies to new draft)", from: "Overturn outcome"
      fill_in "Overturn reason", with: "Should have been approved originally."
      click_button "Record formal overturn"
    end

    expect(page).to have_content("Formal overturn recorded. Credit remains refunded; the author can copy to a new draft.")
    expect(page).to have_content("audit record")
    expect(page).to have_content("Should have been approved originally.")
    expect(shout_out.reload.moderation_status).to eq("rejected")
    expect(shout_out.funding_status).to eq("refunded")

    sign_in author
    visit shout_out_path(shout_out)
    expect(page).to have_no_content("Should have been approved originally.")
    expect(page).to have_content("An admin overturned the earlier moderation decision.")
    expect(page).to have_button("Copy to new draft")
  end

  it "lets an admin resolve an escalated decision via formal overturn" do
    quest = create(:quest, created_by: author, name: "Escalated overturn trivia")
    MixingBoard::Review.call(
      record: quest,
      actor: reviewer,
      action: "reject",
      revision: 1,
      status: "pending",
      internal_reason: "Initial reject"
    )
    escalation = MixingBoard::Escalate.call(
      subject: quest,
      actor: reviewer,
      reason: "Needs admin precedent check",
      request_key: "ui-esc-overturn-1",
      revision: 1,
      status: "rejected"
    )

    sign_in admin
    visit escalation_path(escalation)
    select "Overturn and approve", from: "Resolution"
    fill_in "Resolution reason", with: "Approved on escalation overturn."
    click_button "Resolve escalation"

    expect(page).to have_content("Escalation resolved.")
    expect(page).to have_content("Formal overturn")
    expect(page).to have_content("Overturns reject decision")
    expect(quest.reload).to be_approved
  end
end
