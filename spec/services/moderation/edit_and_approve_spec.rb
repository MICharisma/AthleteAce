require "rails_helper"

RSpec.describe Moderation::EditAndApprove do
  let(:author) { create(:ace) }
  let(:reviewer) { create(:ace, moderator: true) }

  it "atomically saves edits, increments revision, approves, and records MixingBoard edit signal" do
    quest = create(:quest, created_by: author, name: "Starting linup", description: "Original text")

    described_class.call(
      record: quest,
      actor: reviewer,
      revision: 1,
      status: "pending",
      attributes: { name: "Starting lineup", description: "Polished roster quest" },
      reason: "Fixed spelling"
    )

    expect(quest.reload).to be_approved
    expect(quest.name).to eq("Starting lineup")
    expect(quest.description).to eq("Polished roster quest")
    expect(quest.moderation_revision).to eq(2)

    decisions = quest.moderation_decisions.order(:created_at, :id)
    expect(decisions.pluck(:action, :revision, :reason)).to eq([
      [ "submitted", 1, nil ],
      [ "submitted", 2, "Content changed" ],
      [ "approved", 2, "Fixed spelling" ]
    ])
    expect(decisions.last.disposition).to eq("approve_after_edit")
    expect(decisions.second.actor).to eq(reviewer)

    signals = MixingBoard::Signal.where(decision_id: decisions.last.id)
    expect(signals.find_by!(role: "author").signal_kind).to eq("author_approved_after_edit")
  end

  it "approves cleanly without bumping revision when editable fields are unchanged" do
    spectrum = create(:spectrum, created_by: author, name: "Vision", low_label: "Low", high_label: "High")

    described_class.call(
      record: spectrum,
      actor: reviewer,
      revision: 1,
      status: "pending",
      attributes: { name: "Vision", low_label: "Low", high_label: "High" }
    )

    expect(spectrum.reload).to be_approved
    expect(spectrum.moderation_revision).to eq(1)
    expect(spectrum.moderation_decisions.last.disposition).to eq("clean_approve")
  end

  it "supports editing highlight position and required flag" do
    quest = create(:quest)
    achievement = create(:achievement)
    highlight = create(:highlight, quest: quest, achievement: achievement, created_by: author, position: 1, required: true)

    described_class.call(
      record: highlight,
      actor: reviewer,
      revision: 1,
      status: "pending",
      attributes: { position: "4", required: "0" }
    )

    expect(highlight.reload).to have_attributes(moderation_status: "approved", moderation_revision: 2, position: 4, required: false)
  end

  it "forbids editing paid shout-outs during review" do
    team = create(:team)
    buy_credit(author, amount: 500)
    shout_out = submit_credit(ace: author, target: team, message: "Immutable message", bid: 150)

    expect {
      described_class.call(
        record: shout_out,
        actor: reviewer,
        revision: 1,
        status: "pending",
        attributes: { message: "Edited message", bid_cents: 50 }
      )
    }.to raise_error(Moderation::Review::Forbidden, /immutable/)

    expect(shout_out.reload).to have_attributes(message: "Immutable message", bid_cents: 150, moderation_status: "pending")
  end

  it "enforces self-review, escalation locks, stale revision checks, and non-pending status guards" do
    own_quest = create(:quest, created_by: reviewer)
    expect {
      described_class.call(record: own_quest, actor: reviewer, revision: 1, status: "pending", attributes: { name: "Self edit" })
    }.to raise_error(Moderation::Review::Forbidden)

    quest = create(:quest, created_by: author)
    expect {
      described_class.call(record: quest, actor: reviewer, revision: 99, status: "pending", attributes: { name: "Stale" })
    }.to raise_error(Moderation::Review::Conflict)

    Moderation::Escalate.call(
      subject: quest,
      actor: create(:ace, moderator: true),
      reason: "Needs admin",
      request_key: SecureRandom.uuid,
      revision: 1,
      status: "pending"
    )
    expect {
      described_class.call(record: quest, actor: create(:ace, :admin), revision: 1, status: "pending", attributes: { name: "Escalated" })
    }.to raise_error(Moderation::Review::Forbidden, /escalated/i)
  end
end
