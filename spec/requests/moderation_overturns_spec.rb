require "rails_helper"
require "csv"

RSpec.describe "Formal moderation overturns", type: :request do
  let(:author) { create(:ace, username: "wrigley_wes", display_name: "Wes Miller") }
  let(:reviewer) { create(:ace, moderator: true, username: "roster_rae", display_name: "Rae Carter") }
  let(:admin) { create(:ace, :admin, username: "admin_jordan", display_name: "Jordan Lee") }
  let(:other_admin) { create(:ace, :admin, username: "admin_sam", display_name: "Sam Rivera") }

  def overturn_post(item, target:, outcome:, reason: "Reviewed policy precedent", status: item.moderation_status, revision: item.moderation_revision)
    post overturn_moderation_item_path(type: item.class.name, id: item.id, queue_status: status), params: {
      revision: revision,
      status: status,
      target_decision_id: target.id,
      outcome: outcome,
      reason: reason
    }
  end

  it "restricts formal overturns to non-conflicted admins and honors open escalation freezes" do
    quest = create(:quest, created_by: author, name: "Cubs batting order")
    reject_decision = MixingBoard::Review.call(
      record: quest,
      actor: reviewer,
      action: "reject",
      revision: 1,
      status: "pending",
      internal_reason: "Needs clearer wording"
    )

    # Signed-out, fan, and non-admin moderator are rejected
    overturn_post(quest, target: reject_decision, outcome: "approve")
    expect(response).to redirect_to(new_ace_session_path)

    sign_in author
    overturn_post(quest, target: reject_decision, outcome: "approve")
    expect(response).to have_http_status(:forbidden)

    sign_in create(:ace, moderator: true)
    overturn_post(quest, target: reject_decision, outcome: "approve")
    expect(response).to have_http_status(:forbidden)

    # Author who is admin cannot overturn their own submission
    own_quest = create(:quest, created_by: admin, moderation_status: "pending")
    own_reject = MixingBoard::Review.call(
      record: own_quest,
      actor: reviewer,
      action: "reject",
      revision: 1,
      status: "pending",
      internal_reason: "Unclear"
    )
    sign_in admin
    get moderation_item_path(type: "Quest", id: own_quest.id, queue_status: "rejected")
    expect(response.body).to include("Another admin must overturn your submission.")
    overturn_post(own_quest, target: own_reject, outcome: "approve")
    expect(response).to have_http_status(:forbidden)

    # Original reviewer who is admin cannot overturn their own decision
    self_decided = create(:quest, created_by: author, name: "Self decided quest")
    admin_reject = MixingBoard::Review.call(
      record: self_decided,
      actor: admin,
      action: "reject",
      revision: 1,
      status: "pending",
      internal_reason: "Missing sources"
    )
    get moderation_item_path(type: "Quest", id: self_decided.id, queue_status: "rejected")
    expect(response.body).to include("Another admin must overturn your own decision.")
    overturn_post(self_decided, target: admin_reject, outcome: "approve")
    expect(response).to have_http_status(:forbidden)

    # Reporting admin cannot overturn live ShoutOut while their report is open
    buy_credit(author)
    shout_out = submit_credit(ace: author, target: create(:team), bid: 125)
    approved_decision = review_post(shout_out, action: "approve", reviewer: reviewer)
    shout_out.shout_out_reports.create!(reporter: admin, reason: "Spam")
    get moderation_item_path(type: "ShoutOut", id: shout_out.id, queue_status: "approved")
    expect(response.body).to include("Another admin must decide your report.")
    overturn_post(shout_out, target: approved_decision, outcome: "hide")
    expect(response).to have_http_status(:forbidden)

    # Open escalation freezes direct overturns
    MixingBoard::Escalate.call(
      subject: quest,
      actor: reviewer,
      reason: "Awaiting admin escalation check",
      request_key: "freeze-overturn-1",
      revision: 1,
      status: "rejected"
    )
    overturn_post(quest, target: reject_decision, outcome: "approve")
    expect(response).to have_http_status(:forbidden)
    expect(quest.reload).to be_rejected
  end

  it "overturns free proposal decisions, links history cleanly, blocks duplicates, and respects highlight dependencies" do
    quest = create(:quest, created_by: author, name: "Wrigley trivia")
    reject_decision = MixingBoard::Review.call(
      record: quest,
      actor: reviewer,
      action: "reject",
      revision: 1,
      status: "pending",
      internal_reason: "Too vague"
    )

    sign_in admin
    overturn_post(quest, target: reject_decision, outcome: "approve", reason: "Meets curriculum standards")
    expect(response).to redirect_to(moderation_item_path(type: "Quest", id: quest.id, queue_status: "rejected", item_type: nil, page: 1))
    expect(quest.reload).to be_approved

    overturn_decision = quest.moderation_decisions.where(action: "overturn").sole
    expect(overturn_decision.from_status).to eq("rejected")
    expect(overturn_decision.to_status).to eq("approved")
    expect(overturn_decision.supersedes_decision).to eq(reject_decision)
    expect(reject_decision.reload).to be_overturned
    expect(overturn_decision.signals.pluck(:signal_kind)).to include("author_overturned", "reviewer_overturned_on_appeal")

    # Overturning the same decision twice fails with 409 Conflict
    sign_in other_admin
    overturn_post(quest, target: reject_decision, outcome: "reopen", reason: "Second attempt")
    expect(response).to have_http_status(:conflict)
    expect(quest.reload).to be_approved

    # Reopening / hiding an approved quest with a new decision works
    second_quest = create(:quest, created_by: author, name: "Approved trivia")
    approve_decision = MixingBoard::Review.call(record: second_quest, actor: reviewer, action: "approve", revision: 1, status: "pending")
    overturn_post(second_quest, target: approve_decision, outcome: "reopen", reason: "Needs another look")
    expect(response).to have_http_status(:see_other)
    expect(second_quest.reload.moderation_status).to eq("pending")

    # Highlight dependency guard applies during formal overturn to approved
    pending_quest = create(:quest, created_by: author)
    approved_achievement = create(:achievement)
    highlight = create(:highlight, quest: pending_quest, achievement: approved_achievement, created_by: author)
    hl_reject = MixingBoard::Review.call(record: highlight, actor: reviewer, action: "reject", revision: 1, status: "pending", internal_reason: "Not ready")
    overturn_post(highlight, target: hl_reject, outcome: "approve", reason: "Force approve")
    expect(response).to have_http_status(:conflict)
    expect(highlight.reload).to be_rejected
  end

  it "refunds live funded shout-outs once on hide overturn and keeps refunded shout-outs offline on overturn" do
    buy_credit(author)
    live_post = submit_credit(ace: author, target: create(:team), bid: 150)
    approve_decision = review_post(live_post, action: "approve", reviewer: reviewer)
    report = live_post.shout_out_reports.create!(reporter: create(:ace), reason: "Spam")

    sign_in admin
    overturn_post(live_post, target: approve_decision, outcome: "hide", reason: "Overturned after report review")
    expect(response).to have_http_status(:see_other)
    expect(live_post.reload.moderation_status).to eq("hidden")
    expect(live_post.funding_status).to eq("refunded")
    expect(CreditAccount.for(author).available_cents).to eq(1000)
    expect(CreditEntry.where(source: live_post, kind: "refund").count).to eq(1)
    expect(report.reload.resolution).to eq("hidden")

    sign_in author
    get shout_out_path(live_post)
    expect(response.body).not_to include("Overturned after report review")

    # Refunded rejected ShoutOut stays rejected and refunded, forbidding approve/reopen tampering
    refunded_post = submit_credit(ace: author, target: create(:team), bid: 200)
    reject_decision = review_post(refunded_post, action: "reject", reviewer: reviewer)
    expect(CreditAccount.for(author).available_cents).to eq(1000)

    sign_in admin
    %w[approve reopen].each do |disallowed|
      overturn_post(refunded_post, target: reject_decision, outcome: disallowed, reason: "Try to republish free")
      expect(response).to have_http_status(:unprocessable_content)
      expect(refunded_post.reload.moderation_status).to eq("rejected")
      expect(refunded_post.funding_status).to eq("refunded")
    end

    overturn_post(refunded_post, target: reject_decision, outcome: "record_only", reason: "Reviewer misapplied policy; author may resubmit")
    expect(response).to have_http_status(:see_other)
    expect(refunded_post.reload.moderation_status).to eq("rejected")
    expect(refunded_post.funding_status).to eq("refunded")
    expect(CreditAccount.for(author).available_cents).to eq(1000)
    expect(CreditEntry.where(source: refunded_post, kind: "capture").count).to eq(0)

    audit_decision = refunded_post.moderation_decisions.where(action: "overturn").sole
    expect(audit_decision.from_status).to eq("rejected")
    expect(audit_decision.to_status).to eq("rejected")
    expect(audit_decision.supersedes_decision).to eq(reject_decision)

    sign_in author
    get shout_out_path(refunded_post)
    expect(response.body).not_to include("Reviewer misapplied policy; author may resubmit")
    expect(response.body).to include("An admin overturned the earlier moderation decision. Because your bid was already refunded, use Copy to new draft below to submit a newly funded version.")
  end

  it "resolves escalations with formal overturns and exports linked history in decision log HTML and CSV" do
    quest = create(:quest, created_by: author, name: "Escalated roster check")
    reject_decision = MixingBoard::Review.call(
      record: quest,
      actor: reviewer,
      action: "reject",
      revision: 1,
      status: "pending",
      internal_reason: "Initially flagged"
    )
    escalation = MixingBoard::Escalate.call(
      subject: quest,
      actor: reviewer,
      reason: "Needs admin overturn review",
      request_key: "esc-overturn-req-1",
      revision: 1,
      status: "rejected"
    )

    # Original reviewer who is also admin cannot resolve via overturn
    other_quest = create(:quest, created_by: author, name: "Admin self overturn check")
    admin_reject = MixingBoard::Review.call(record: other_quest, actor: admin, action: "reject", revision: 1, status: "pending", internal_reason: "Strict reject")
    other_esc = MixingBoard::Escalate.call(subject: other_quest, actor: reviewer, reason: "Recheck", request_key: "esc-overturn-self-1", revision: 1, status: "rejected")
    sign_in admin
    patch escalation_path(other_esc), params: { resolution: "overturn:approve", reason: "Own reject", version: 0 }
    expect(response).to have_http_status(:forbidden)
    expect(admin_reject.reload).not_to be_overturned

    # Admin resolves escalation via overturn:approve with idempotent replay
    2.times do
      patch escalation_path(escalation), params: { resolution: "overturn:approve", reason: "Policy supports this quest", version: 0 }
    end
    expect(response).to have_http_status(:see_other)
    expect(quest.reload).to be_approved
    expect(escalation.reload.resolution).to eq("overturn")
    expect(escalation.resolution_decision.supersedes_decision).to eq(reject_decision)

    get escalation_path(escalation)
    expect(response.body).to include("Formal overturn", "Overturns reject decision")

    # Refunded ShoutOut escalation resolves via overturn:record_only without credit mutation
    buy_credit(author)
    shout_out = submit_credit(ace: author, target: create(:team), bid: 150)
    so_reject = review_post(shout_out, action: "reject", reviewer: reviewer)
    so_esc = MixingBoard::Escalate.call(
      subject: shout_out,
      actor: reviewer,
      reason: "Borderline policy case after reject",
      request_key: "esc-so-overturn-1",
      revision: 1,
      status: "rejected"
    )
    patch escalation_path(so_esc), params: { resolution: "overturn:record_only", reason: "Overturn noted for record", version: 0 }
    expect(response).to have_http_status(:see_other)
    expect(shout_out.reload.moderation_status).to eq("rejected")
    expect(shout_out.funding_status).to eq("refunded")
    expect(so_esc.reload.resolution_decision.supersedes_decision).to eq(so_reject)

    # Decision log HTML & CSV surface formal overturns and superseded decision linkage
    get moderation_log_path, params: { decision_action: "overturn" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Overturn", "Overturns reject decision", "audit record", "Policy supports this quest")

    get moderation_log_path(format: :csv), params: { decision_action: "overturn" }
    expect(response).to have_http_status(:ok)
    rows = CSV.parse(response.body, headers: true)
    expect(rows.map { |row| row["supersedes_decision_id"] }).to contain_exactly(reject_decision.id, so_reject.id)
    expect(rows.map { |row| row["action"] }.uniq).to eq([ "overturn" ])
  end
end
