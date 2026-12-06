require "rails_helper"

RSpec.describe Admin::ModerationOversight do
  around { |example| travel_to(Time.utc(2026, 10, 25, 12)) { example.run } }

  let(:shared_id) { SecureRandom.uuid_v7 }
  let(:quest) { create :quest, id: shared_id, name: "Learn the Northern backcourt" }

  def event(action:, at:, revision: 1, subject: quest, from: nil, to: nil, supersedes: nil)
    status_for = { "submit" => "pending", "reopen" => "pending", "approve" => "approved", "reject" => "rejected", "hide" => "hidden" }
    MixingBoard::Decision.create! subject: subject, actor: nil, actor_kind: "human", decision_mode: "human",
      action: action, disposition: "clean_approve", severity: "none", revision: revision,
      from_status: from, to_status: to || status_for.fetch(action), supersedes_decision: supersedes,
      created_at: at, snapshot: { "name" => subject.name }
  end

  it "counts only recorded review transitions and fills zero UTC dates through the as-of time" do
    event action: "approve", from: "pending", at: Time.utc(2026, 10, 23, 23, 59, 59)
    event action: "reject", from: "pending", at: Time.utc(2026, 10, 25, 0)
    event action: "hide", from: "approved", at: Time.utc(2026, 10, 25, 13)
    event action: "approve", from: nil, at: Time.utc(2026, 10, 24, 10)
    event action: "approve", from: "approved", at: Time.utc(2026, 10, 24, 11)
    event action: "hide", from: "pending", at: Time.utc(2026, 10, 24, 11)
    event action: "submit", from: "approved", at: Time.utc(2026, 10, 24, 11)
    stats = described_class.new(from: "2026-10-23", through: "2026-10-25")
    expect(stats.counts).to eq("approve" => 1, "reject" => 1)
    expect(stats.daily).to eq(Date.new(2026, 10, 23) => 1, Date.new(2026, 10, 24) => 0, Date.new(2026, 10, 25) => 1)
    expect(stats.by_type).to eq([ "Quest", "approve" ] => 1, [ "Quest", "reject" ] => 1)
  end

  it "measures separate pending cycles on a revision and can use a start before the date range" do
    event action: "submit", at: Time.utc(2026, 10, 19, 10)
    event action: "reject", from: "pending", at: Time.utc(2026, 10, 20, 10)
    event action: "reopen", from: "rejected", at: Time.utc(2026, 10, 21, 10)
    event action: "approve", from: "pending", at: Time.utc(2026, 10, 21, 12)
    stats = described_class.new(from: "2026-10-20", through: "2026-10-21")
    expect(stats.pending_wait).to eq(matched: 2, total: 2, median_seconds: 13.hours.to_f)
    expect(stats.counts).to eq("reject" => 1, "reopen" => 1, "approve" => 1)
  end

  it "does not invent waits for missing, inconsistent or different-revision pairs" do
    event action: "submit", at: Time.utc(2026, 10, 20, 10)
    event action: "approve", from: "pending", at: Time.utc(2026, 10, 20, 11)
    event action: "approve", from: "pending", at: Time.utc(2026, 10, 20, 12)
    event action: "reject", from: "pending", revision: 2, at: Time.utc(2026, 10, 20, 13)
    event action: "submit", revision: 3, at: Time.utc(2026, 10, 20, 14)
    event action: "approve", from: "pending", revision: 4, at: Time.utc(2026, 10, 20, 15)
    event action: "reopen", from: "approved", revision: 5, at: Time.utc(2026, 10, 20, 16)
    event action: "approve", from: "pending", revision: 5, at: Time.utc(2026, 10, 20, 17)
    stats = described_class.new
    expect(stats.pending_wait).to eq(matched: 1, total: 5, median_seconds: 1.hour.to_f)
  end

  it "uses event ids for equal timestamps and retains genuine zero-second waits" do
    at = Time.utc(2026, 10, 24, 10)
    event action: "submit", at: at
    event action: "approve", from: "pending", at: at
    expect(described_class.new.pending_wait).to eq(matched: 1, total: 1, median_seconds: 0.0)
  end

  it "keeps types and subject ids separate and filters by the decision's content type" do
    spectrum = create :spectrum, id: shared_id, name: "Composure"
    event action: "submit", at: Time.utc(2026, 10, 24, 10)
    event action: "approve", from: "pending", subject: spectrum, at: Time.utc(2026, 10, 24, 11)
    stats = described_class.new(type: "Spectrum")
    expect(stats.counts).to eq("approve" => 1)
    expect(stats.pending_wait).to eq(matched: 0, total: 1, median_seconds: nil)
  end

  it "retains the audit measurements when the original content is deleted" do
    event action: "submit", at: Time.utc(2026, 10, 24, 10)
    event action: "approve", from: "pending", at: Time.utc(2026, 10, 24, 11)
    quest.destroy!
    expect(described_class.new.pending_wait).to eq(matched: 1, total: 1, median_seconds: 1.hour.to_f)
  end

  it "uses UTC days even when the connection and application time zones differ" do
    event action: "approve", from: "pending", at: Time.utc(2026, 10, 24, 0, 15)
    original_zone = ActiveRecord::Base.connection.select_value("SHOW TIME ZONE")
    ActiveRecord::Base.connection.execute("SET TIME ZONE 'America/New_York'")
    Time.use_zone("Pacific/Honolulu") do
      stats = described_class.new(from: "2026-10-24", through: "2026-10-24")
      expect(stats.daily).to eq(Date.new(2026, 10, 24) => 1)
    end
  ensure
    ActiveRecord::Base.connection.execute("SET TIME ZONE #{ActiveRecord::Base.connection.quote(original_zone)}") if original_zone
  end

  it "starts a shout-out's wait at its funded submission rather than its unfunded creation" do
    author = create :ace
    player = create :player
    post = author.shout_outs.create! target: player, target_name: player.name, draft_revision: 0,
      message: "A clear pass to the open teammate.", bid_cents: 100, payment_method: "credit", created_at: 2.days.ago
    expect(post.moderation_decisions).to be_empty
    buy_credit author
    post.reserve_credit!
    review_post post, action: "approve"
    stats = described_class.new(type: "ShoutOut")
    expect(stats.counts).to eq("approve" => 1)
    expect(stats.pending_wait).to eq(matched: 1, total: 1, median_seconds: 0.0)
  end

  it "bounds daily charts and rejects invalid filters" do
    expect(described_class.new(from: "2025-10-25", through: "2026-10-25").daily.size).to eq(366)
    [ { from: "2025-10-24" }, { from: "2026-10-26" }, { through: "2026-10-26" }, { from: "2026-02-30" }, { type: "Ace" }, { from: { day: "25" } } ].each do |filters|
      expect { described_class.new(**filters) }.to raise_error(ArgumentError)
    end
  end

  it "measures decision-cohort overturn rates honestly and respects as-of, linkage, type filters, and deletions" do
    expect(described_class.new.overturn_rate).to eq(overturned: 0, reviewed: 0, rate: nil, recorded_in_range: 0)

    # Trusted creation (from: nil) and reopen do not enter the reviewed denominator; ordinary hide/reopen are not overturns
    event action: "approve", from: nil, at: Time.utc(2026, 10, 20, 9)
    rejected = event action: "reject", from: "pending", at: Time.utc(2026, 10, 20, 10)
    approved = event action: "approve", from: "pending", at: Time.utc(2026, 10, 21, 10)
    event action: "hide", from: "approved", at: Time.utc(2026, 10, 21, 12)
    event action: "reopen", from: "hidden", at: Time.utc(2026, 10, 21, 13)

    baseline = described_class.new(from: "2026-10-20", through: "2026-10-21")
    expect(baseline.overturn_rate).to eq(overturned: 0, reviewed: 3, rate: 0.0, recorded_in_range: 0)

    # Cohort overturn recorded after `through` still counts against the original decision's date window while recorded_in_range stays 0
    event action: "overturn", from: "rejected", to: "approved", supersedes: rejected, at: Time.utc(2026, 10, 24, 9)
    # Unlinked overturn and future (> as_of) overturn do not count as overturned
    event action: "overturn", from: "approved", to: "hidden", supersedes: nil, at: Time.utc(2026, 10, 20, 15)
    event action: "overturn", from: "approved", to: "hidden", supersedes: approved, at: Time.utc(2026, 10, 25, 13)

    expect(described_class.new(from: "2026-10-20", through: "2026-10-21").overturn_rate)
      .to eq(overturned: 1, reviewed: 3, rate: 1.fdiv(3), recorded_in_range: 1)

    # Audit-only overturn on another type isolates via type filter and survives deletion
    spectrum = create :spectrum, id: shared_id, name: "Composure"
    spec_reject = event action: "reject", from: "pending", subject: spectrum, at: Time.utc(2026, 10, 21, 8)
    event action: "overturn", from: "rejected", to: "rejected", subject: spectrum, supersedes: spec_reject, at: Time.utc(2026, 10, 21, 9)
    spectrum.destroy!

    expect(described_class.new(from: "2026-10-21", through: "2026-10-21", type: "Spectrum").overturn_rate)
      .to eq(overturned: 1, reviewed: 1, rate: 1.0, recorded_in_range: 1)
  end
end
