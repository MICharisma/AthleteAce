require "rails_helper"

RSpec.describe "Content moderation" do
  let(:author) { create(:ace) }
  let(:reviewer) { create(:ace, role: "moderator") }

  it "holds fan content, trusts catalog and admin creation, and records initial decisions" do
    [ create(:quest, created_by: author), create(:achievement, created_by: author),
      create(:spectrum, created_by: author) ].each do |item|
      expect(item.moderation_status).to eq("pending")
      expect(item.moderation_decisions.first.action).to eq("submit")
    end
    expect(create(:quest).moderation_status).to eq("approved")
    expect(create(:quest, created_by: create(:ace, :admin)).moderation_status).to eq("approved")
  end

  it "rejects self-review and stale decisions and records overrides without rewriting history" do
    item = create(:quest, created_by: reviewer)
    expect {
      MixingBoard::Review.call(record: item, actor: reviewer, action: "approve", revision: 1, status: "pending")
    }.to raise_error(MixingBoard::Unauthorized)
    admin = create(:ace, :admin)
    MixingBoard::Review.call(record: item, actor: admin, action: "reject", revision: 1, status: "pending", internal_reason: "Unclear target")
    expect {
      MixingBoard::Review.call(record: item, actor: admin, action: "approve", revision: 1, status: "pending")
    }.to raise_error(MixingBoard::Conflict)
    MixingBoard::Review.call(record: item, actor: admin, action: "reopen", revision: 1, status: "rejected", internal_reason: "New evidence")
    MixingBoard::Review.call(record: item, actor: admin, action: "approve", revision: 1, status: "pending")
    expect(item.moderation_decisions.order(:created_at, :id).pluck(:action)).to eq(%w[submit reject reopen approve])
    expect { item.moderation_decisions.first.update!(internal_reason: "Rewritten") }.to raise_error(ActiveRecord::ReadOnlyRecord)
  end

  it "invalidates approval after an edit and keeps the previous content snapshot" do
    item = create(:quest, created_by: author, name: "Original")
    MixingBoard::Review.call(record: item, actor: reviewer, action: "approve", revision: 1, status: "pending")
    item.moderation_editor = create(:ace, :admin)
    item.update!(name: "Changed")
    expect(item.moderation_revision).to eq(2)
    expect(item.moderation_status).to eq("pending")
    expect(item.moderation_decisions.where(action: "approve").first.snapshot["name"]).to eq("Original")
    expect(item.moderation_decisions.order(:created_at, :id).last.actor).to eq(item.moderation_editor)
  end

  it "rejects concurrent stale edits instead of reusing a content revision" do
    original = create(:quest, created_by: author)
    stale = Quest.find(original.id)
    original.update!(name: "First edit")
    expect { stale.update!(name: "Overlapping edit") }.to raise_error(ActiveRecord::StaleObjectError)
    expect(original.reload.moderation_revision).to eq(2)
  end

  it "preserves an explicit imported rejection instead of publishing restored content" do
    restored = create(:quest, moderation_status: "rejected")
    expect(restored.reload.moderation_status).to eq("rejected")
    expect(restored.moderation_decisions.first).to have_attributes(to_status: "rejected")
  end

  it "prevents a pending highlight or achievement from changing public goal requirements" do
    quest = create(:quest)
    goal = create(:goal, quest: quest, progress: 1)
    create(:highlight, quest: quest)
    pending = create(:highlight, quest: quest, created_by: author)
    create(:highlight, quest: quest, achievement: create(:achievement, created_by: author))
    expect(goal.required_achievements.count).to eq(1)
    expect(goal.percent_complete).to eq(100)
    expect(quest.required_achievements).not_to include(pending.achievement)
  end

  it "tracks quest approved_at from the current revision's approval decision" do
    quest = nil
    travel_to(Time.utc(2026, 10, 20, 12)) { quest = create(:quest, created_by: author) }
    expect(quest.approved_at).to be_nil

    travel_to(Time.utc(2026, 10, 22, 0, 30)) do
      MixingBoard::Review.call(record: quest, actor: reviewer, action: "approve", revision: quest.moderation_revision, status: quest.moderation_status)
    end
    expect(quest.reload.approved_at.utc).to eq(Time.utc(2026, 10, 22, 0, 30))

    quest.update!(description: "A revised roster challenge")
    expect(quest.reload.approved_at).to be_nil

    travel_to(Time.utc(2026, 10, 23, 18)) do
      MixingBoard::Review.call(record: quest, actor: reviewer, action: "approve", revision: quest.moderation_revision, status: quest.moderation_status)
    end
    expect(quest.reload.approved_at.utc).to eq(Time.utc(2026, 10, 23, 18))

    MixingBoard::Decision.where(subject: quest).delete_all
    expect(quest.approved_at).to be_nil
  end
end
