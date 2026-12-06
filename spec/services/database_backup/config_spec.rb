# frozen_string_literal: true

require "rails_helper"

RSpec.describe DatabaseBackup::Config do
  let(:full_env) do
    {
      "BACKUP_BUCKET" => "athleteace-backups",
      "BACKUP_ENDPOINT" => "https://t3.storageapi.dev",
      "BACKUP_ACCESS_KEY_ID" => "key_id",
      "BACKUP_SECRET_ACCESS_KEY" => "secret_key"
    }
  end

  it "treats empty environment as unconfigured with safe defaults" do
    config = described_class.new(env: {}, rails_env: "staging")

    expect(config).not_to be_configured
    expect(config).not_to be_partially_configured
    expect(config.region).to eq("auto")
    expect(config.prefix).to eq("pg/staging")
    expect(config).not_to be_force_path_style
    expect(config.retention).to eq(daily: 7, weekly: 4, monthly: 6)
    expect(config.stale_after_hours).to eq(36)
    expect { config.validate! }.to raise_error(DatabaseBackup::Config::ConfigurationError, /BACKUP_BUCKET/)
  end

  it "flags partial configuration clearly" do
    config = described_class.new(env: { "BACKUP_BUCKET" => "athleteace-backups" }, rails_env: "production")

    expect(config).not_to be_configured
    expect(config).to be_partially_configured
    expect(config.missing_required_keys).to eq(%w[BACKUP_ENDPOINT BACKUP_ACCESS_KEY_ID BACKUP_SECRET_ACCESS_KEY])
  end

  it "normalizes custom prefix, boolean flags, and positive/non-negative numeric overrides" do
    env = full_env.merge(
      "BACKUP_REGION" => "us-east-1",
      "BACKUP_PREFIX" => "/custom/pg-dumps/",
      "BACKUP_FORCE_PATH_STYLE" => "true",
      "BACKUP_RETENTION_DAILY" => "14",
      "BACKUP_RETENTION_WEEKLY" => "0",
      "BACKUP_RETENTION_MONTHLY" => "-5",
      "BACKUP_STALE_AFTER_HOURS" => "0"
    )
    config = described_class.new(env: env, rails_env: "production")

    expect(config).to be_configured
    expect(config.region).to eq("us-east-1")
    expect(config.prefix).to eq("custom/pg-dumps")
    expect(config).to be_force_path_style
    expect(config.retention).to eq(daily: 14, weekly: 0, monthly: 0)
    expect(config.stale_after_hours).to eq(1)
    expect(config.validate!).to eq(config)
  end
end
