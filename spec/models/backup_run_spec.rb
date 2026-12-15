# frozen_string_literal: true

require "rails_helper"

RSpec.describe BackupRun, type: :model do
  it "validates status, trigger, database_name, started_at, and pruned_count" do
    run = described_class.new
    expect(run).not_to be_valid
    expect(run.errors[:database_name]).to be_present
    expect(run.errors[:started_at]).to be_present

    valid = described_class.new(
      status: "succeeded",
      trigger: "scheduled",
      database_name: "athlete_ace_test",
      started_at: Time.utc(2026, 12, 6, 4, 15, 0),
      finished_at: Time.utc(2026, 12, 6, 4, 15, 12),
      pruned_count: 2
    )
    expect(valid).to be_valid
    expect(valid).to be_succeeded
    expect(valid.duration_seconds).to eq(12.0)

    valid.status = "unknown"
    valid.trigger = "cron"
    valid.pruned_count = -1
    expect(valid).not_to be_valid
    expect(valid.errors[:status]).to be_present
    expect(valid.errors[:trigger]).to be_present
    expect(valid.errors[:pruned_count]).to be_present
  end

  it "orders recent runs descending and filters succeeded and failed scopes" do
    older = described_class.create!(
      status: "failed",
      trigger: "scheduled",
      database_name: "db",
      started_at: 2.hours.ago
    )
    newer = described_class.create!(
      status: "succeeded",
      trigger: "manual",
      database_name: "db",
      started_at: 1.hour.ago,
      finished_at: 59.minutes.ago
    )

    expect(described_class.newest_first).to eq([ newer, older ])
    expect(described_class.succeeded).to eq([ newer ])
    expect(described_class.failed).to eq([ older ])
  end
end
