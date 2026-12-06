require "rails_helper"

RSpec.describe "Moderation scenario factories" do
  let(:reviewer) { create(:ace, :moderator) }

  it "creates aces with moderator, suspended, and credit traits" do
    mod = create(:ace, :moderator)
    suspended = create(:ace, :suspended)
    funded = create(:ace, :with_credit, credit_cents: 3500)

    expect(mod).to be_can_moderate
    expect(suspended).to be_suspended
    expect(CreditAccount.for(funded).available_cents).to eq(3500)
  end

  it "covers pending, needs_edit, borderline, spam, overdue, and decided proposal states" do
    pending_quest = create(:quest, :needs_edit, :overdue)
    edited_quest = create(:quest, :edited_and_approved, reviewer: reviewer)
    hidden_quest = create(:quest, :hidden_by_reviewer, reviewer: reviewer)
    overdue_achievement = create(:achievement, :needs_edit, :overdue)
    rejected_spectrum = create(:spectrum, :rejected_by_reviewer, reviewer: reviewer)
    highlight_with_parents = create(:highlight, :with_pending_parents, :overdue)

    expect(pending_quest.moderation_status).to eq("pending")
    expect(pending_quest.created_at).to be < 48.hours.ago
    expect(edited_quest).to be_approved
    expect(edited_quest.moderation_revision).to eq(2)
    expect(edited_quest.moderation_decisions.last.disposition).to eq("approve_after_edit")
    expect(hidden_quest.moderation_status).to eq("hidden")
    expect(overdue_achievement.created_at).to be < 48.hours.ago
    expect(rejected_spectrum.moderation_status).to eq("rejected")
    expect(highlight_with_parents.quest.moderation_status).to eq("pending")
    expect(highlight_with_parents.achievement.moderation_status).to eq("pending")
  end

  it "covers funded shout-out review, refund, overdue, and reported states" do
    author = create(:ace)
    pending_post = create(:funded_shout_out, :high_bid, :overdue, author: author)
    rejected_post = create(:funded_shout_out, :rejected_by_reviewer, :spam, reviewer: reviewer)
    hidden_post = create(:funded_shout_out, :hidden_by_reviewer, reviewer: reviewer)
    reported_post = create(:funded_shout_out, :reported, reviewer: reviewer)

    expect(pending_post).to have_attributes(moderation_status: "pending", funding_status: "reserved", bid_cents: 1500)
    expect(pending_post.created_at).to be < 24.hours.ago
    expect(rejected_post).to have_attributes(moderation_status: "rejected", funding_status: "refunded")
    expect(hidden_post).to have_attributes(moderation_status: "hidden", funding_status: "refunded")
    expect(reported_post.shout_out_reports.open.count).to eq(1)
  end

  it "builds content and account escalations plus content reports" do
    content_escalation = create(:moderation_escalation)
    account_escalation = create(:moderation_escalation, subject: create(:ace), requested_by: reviewer)
    report = create(:moderation_report, :harassment)

    expect(content_escalation).to be_persisted
    expect(account_escalation.subject_type).to eq("Ace")
    expect(report).to have_attributes(reason: "harassment")
  end
end
