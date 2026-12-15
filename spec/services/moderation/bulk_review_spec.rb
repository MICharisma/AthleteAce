require "rails_helper"

RSpec.describe MixingBoard::BulkReview do
  let(:author) { create(:ace) }
  let(:reviewer) { create(:ace, role: "moderator") }

  def token_for(record)
    described_class.selection_token(record)
  end

  it "approves a mixed batch including funded shout-outs and parented highlights when ordered before highlights" do
    quest = create(:quest, created_by: author, name: "Batch quest")
    achievement = create(:achievement, created_by: author, name: "Batch achievement")
    highlight = create(:highlight, quest: quest, achievement: achievement, created_by: author)
    team = create(:team)
    buy_credit(author, amount: 500)
    shout_out = submit_credit(ace: author, target: team, bid: 200)

    result = described_class.call(
      tokens: [ token_for(highlight), token_for(quest), token_for(achievement), token_for(shout_out) ],
      actor: reviewer,
      action: "approve",
      internal_reason: "Batch cleared",
      order_by: ->(entry, index, action) { [ action == "approve" && entry[:type] == "Highlight" ? 1 : 0, index ] }
    )

    expect(result.applied.size).to eq(4)
    expect(result.skipped).to be_empty
    expect([ quest, achievement, highlight, shout_out ].map { |record| record.reload.moderation_status }).to all(eq("approved"))
    expect(author.reload.credit_account.reserved_cents).to eq(0)
    expect(shout_out.funding_status).to eq("spent")
  end

  it "rejects selected submissions with a reason and releases shout-out credit" do
    spectrum = create(:spectrum, created_by: author, name: "Batch spectrum")
    team = create(:team)
    buy_credit(author, amount: 500)
    shout_out = submit_credit(ace: author, target: team, bid: 200)

    result = described_class.call(
      tokens: [ token_for(spectrum), token_for(shout_out) ],
      actor: reviewer,
      action: "reject",
      internal_reason: "Duplicate batch submission"
    )

    expect(result.applied.size).to eq(2)
    expect(result.skipped).to be_empty
    expect(spectrum.reload.moderation_status).to eq("rejected")
    expect(shout_out.reload.moderation_status).to eq("rejected")
    expect(author.reload.credit_account.available_cents).to eq(500)
    expect(author.credit_account.reserved_cents).to eq(0)
  end

  it "skips stale, escalated, or self-authored items without aborting valid selections" do
    valid_quest = create(:quest, created_by: author, name: "Valid quest")
    stale_quest = create(:quest, created_by: author, name: "Stale quest")
    stale_token = token_for(stale_quest)
    stale_quest.update!(name: "Edited concurrently")

    escalated_quest = create(:quest, created_by: author, name: "Escalated quest")
    MixingBoard::Escalate.call(
      subject: escalated_quest,
      actor: create(:ace, role: "moderator"),
      reason: "Needs admin review",
      request_key: SecureRandom.uuid,
      revision: escalated_quest.moderation_revision,
      status: escalated_quest.moderation_status
    )

    own_quest = create(:quest, created_by: reviewer, name: "Own quest")

    result = described_class.call(
      tokens: [ token_for(valid_quest), stale_token, token_for(escalated_quest), token_for(own_quest) ],
      actor: reviewer,
      action: "approve"
    )

    expect(result.applied.map { |entry| entry[:record] }).to eq([ valid_quest ])
    expect(result.skipped.size).to eq(3)
    expect(valid_quest.reload).to be_approved
    expect(stale_quest.reload.moderation_status).to eq("pending")
    expect(escalated_quest.reload.moderation_status).to eq("pending")
    expect(own_quest.reload.moderation_status).to eq("pending")
  end

  it "rejects unauthorized callers, missing rejection reasons, and malformed or oversized batches" do
    quest = create(:quest, created_by: author)
    fan = create(:ace)

    expect {
      described_class.call(tokens: [ token_for(quest) ], actor: fan, action: "approve")
    }.to raise_error(MixingBoard::Unauthorized)

    expect {
      described_class.call(tokens: [ token_for(quest) ], actor: reviewer, action: "reject", internal_reason: "  ")
    }.to raise_error(ArgumentError, /reason/i)

    expect {
      described_class.call(tokens: [], actor: reviewer, action: "approve")
    }.to raise_error(ArgumentError, /Select at least one/)

    expect {
      described_class.call(tokens: [ "bad-token" ], actor: reviewer, action: "approve")
    }.to raise_error(ArgumentError, /Invalid selection token/)

    expect {
      described_class.call(tokens: Array.new(26, token_for(quest)), actor: reviewer, action: "approve")
    }.to raise_error(ArgumentError, /at most 25/)
  end
end
