# frozen_string_literal: true

require "rails_helper"

RSpec.describe DatabaseBackup::Retention do
  def key_for(time, db: "athlete_ace_staging")
    "pg/staging/#{db}_#{time.utc.strftime('%Y%m%d_%H%M%SZ')}.dump"
  end

  it "parses valid UTC dump timestamps and ignores unrelated or invalid keys" do
    key = key_for(Time.utc(2026, 12, 6, 4, 15, 9))
    expect(described_class.parse_timestamp(key)).to eq(Time.utc(2026, 12, 6, 4, 15, 9))
    expect(described_class.parse_timestamp("pg/staging/notes.txt")).to be_nil
    expect(described_class.parse_timestamp("pg/staging/db_20261399_000000Z.dump")).to be_nil
  end

  it "retains daily, weekly, and monthly GFS anchors while ignoring non-backup keys and protecting current key" do
    # Build 2 same-day runs plus daily/weekly/monthly history spanning 8 months
    same_day_early = key_for(Time.utc(2026, 12, 6, 1, 0, 0))
    same_day_latest = key_for(Time.utc(2026, 12, 6, 4, 15, 0))
    dec5 = key_for(Time.utc(2026, 12, 5, 4, 15, 0))
    dec4 = key_for(Time.utc(2026, 12, 4, 4, 15, 0))
    dec3 = key_for(Time.utc(2026, 12, 3, 4, 15, 0))
    dec2 = key_for(Time.utc(2026, 12, 2, 4, 15, 0))
    dec1 = key_for(Time.utc(2026, 12, 1, 4, 15, 0))
    nov30 = key_for(Time.utc(2026, 11, 30, 4, 15, 0)) # 7th distinct day
    nov29 = key_for(Time.utc(2026, 11, 29, 4, 15, 0)) # Sunday of prior ISO week (kept via weekly)
    nov25 = key_for(Time.utc(2026, 11, 25, 4, 15, 0)) # extra day in same week (pruned)
    nov22 = key_for(Time.utc(2026, 11, 22, 4, 15, 0)) # weekly anchor 3
    nov15 = key_for(Time.utc(2026, 11, 15, 4, 15, 0)) # weekly anchor 4
    nov08 = key_for(Time.utc(2026, 11, 8, 4, 15, 0))  # 5th week (pruned: Nov already has nov30 as monthly!)
    oct31 = key_for(Time.utc(2026, 10, 31, 4, 15, 0)) # Oct monthly anchor
    sep30 = key_for(Time.utc(2026, 9, 30, 4, 15, 0))  # Sep monthly anchor
    aug31 = key_for(Time.utc(2026, 8, 31, 4, 15, 0))  # Aug monthly anchor
    jul31 = key_for(Time.utc(2026, 7, 31, 4, 15, 0))  # Jul monthly anchor
    jun30 = key_for(Time.utc(2026, 6, 30, 4, 15, 0))  # 7th month (pruned: Dec/Nov/Oct/Sep/Aug/Jul = 6)
    manual_note = "pg/staging/readme.txt"

    objects = [
      same_day_early, same_day_latest, dec5, dec4, dec3, dec2, dec1, nov30,
      nov29, nov25, nov22, nov15, nov08, oct31, sep30, aug31, jul31, jun30, manual_note
    ].map { |k| { key: k } }

    plan = described_class.plan(objects, daily: 7, weekly: 4, monthly: 6, protect_keys: [ same_day_latest ])

    expect(plan[:keep]).to contain_exactly(
      same_day_latest, dec5, dec4, dec3, dec2, dec1, nov30,
      nov29, nov22, nov15,
      oct31, sep30, aug31, jul31
    )
    expect(plan[:delete]).to contain_exactly(same_day_early, nov25, nov08, jun30)
    expect(plan[:delete]).not_to include(manual_note)
  end

  it "always keeps protected keys even if retention slots are zero" do
    k1 = key_for(Time.utc(2026, 12, 6, 4, 15, 0))
    k2 = key_for(Time.utc(2026, 12, 6, 3, 15, 0))

    plan = described_class.plan([ { key: k1 }, { key: k2 } ], daily: 1, weekly: 0, monthly: 0, protect_keys: [ k2 ])

    expect(plan[:keep]).to contain_exactly(k1, k2)
    expect(plan[:delete]).to be_empty
  end
end
