# frozen_string_literal: true

require "rails_helper"
require "aws-sdk-s3"

RSpec.describe DatabaseBackup::Runner do
  let(:db_config) { ActiveRecord::DatabaseConfigurations::HashConfig.new("test", "primary", { database: "athlete_ace_test" }) }
  let(:valid_env) do
    {
      "BACKUP_BUCKET" => "athleteace-backups",
      "BACKUP_ENDPOINT" => "https://t3.storageapi.dev",
      "BACKUP_ACCESS_KEY_ID" => "key",
      "BACKUP_SECRET_ACCESS_KEY" => "secret",
      "BACKUP_RETENTION_DAILY" => "2",
      "BACKUP_RETENTION_WEEKLY" => "0",
      "BACKUP_RETENTION_MONTHLY" => "0"
    }
  end

  it "records a skipped BackupRun when backup credentials are not configured" do
    run = described_class.new(
      config: DatabaseBackup::Config.new(env: {}, rails_env: "test"),
      db_config: db_config,
      trigger: "scheduled"
    ).call

    expect(run).to be_skipped
    expect(run.database_name).to eq("athlete_ace_test")
    expect(run.error_message).to include("BACKUP_BUCKET")
  end

  it "records a failed BackupRun and raises when backup configuration is incomplete" do
    config = DatabaseBackup::Config.new(env: { "BACKUP_BUCKET" => "athleteace-backups" }, rails_env: "test")

    expect do
      described_class.new(config: config, db_config: db_config, trigger: "manual").call
    end.to raise_error(DatabaseBackup::Config::ConfigurationError, /BACKUP_ENDPOINT/)

    latest = BackupRun.newest_first.first
    expect(latest).to be_failed
    expect(latest.bucket).to eq("athleteace-backups")
  end

  it "uploads the dump, records metadata, and prunes expired backups via GFS retention" do
    config = DatabaseBackup::Config.new(env: valid_env, rails_env: "staging")
    s3_client = Aws::S3::Client.new(stub_responses: true)
    now = Time.utc(2026, 12, 6, 4, 15, 0)
    current_key = "pg/staging/athlete_ace_test_20261206_041500Z.dump"
    dec5_key = "pg/staging/athlete_ace_test_20261205_041500Z.dump"
    dec4_key = "pg/staging/athlete_ace_test_20261204_041500Z.dump"

    s3_client.stub_responses(
      :list_objects_v2,
      {
        is_truncated: false,
        contents: [
          { key: current_key, size: 14, last_modified: now },
          { key: dec5_key, size: 14, last_modified: now - 1.day },
          { key: dec4_key, size: 14, last_modified: now - 2.days }
        ]
      }
    )

    run = described_class.new(
      config: config,
      trigger: "manual",
      db_config: db_config,
      s3_client: s3_client,
      dumper: ->(path) { File.binwrite(path, "PGDMP-TEST-DATA") },
      now: -> { now }
    ).call

    expect(run).to be_succeeded
    expect(run.object_key).to eq(current_key)
    expect(run.byte_size).to eq(15)
    expect(run.checksum_sha256).to eq(Digest::SHA256.hexdigest("PGDMP-TEST-DATA"))
    expect(run.pruned_count).to eq(1)
    expect(run.retained_count).to eq(2)

    put_req = s3_client.api_requests.find { |req| req[:operation_name] == :put_object }
    expect(put_req[:params][:bucket]).to eq("athleteace-backups")
    expect(put_req[:params][:key]).to eq(current_key)
    expect(put_req[:params][:metadata]["sha256"]).to eq(run.checksum_sha256)

    delete_reqs = s3_client.api_requests.select { |req| req[:operation_name] == :delete_object }
    expect(delete_reqs.map { |req| req[:params][:key] }).to eq([ dec4_key ])
  end

  it "marks the BackupRun failed if dumping fails" do
    config = DatabaseBackup::Config.new(env: valid_env, rails_env: "staging")
    s3_client = Aws::S3::Client.new(stub_responses: true)

    expect do
      described_class.new(
        config: config,
        db_config: db_config,
        s3_client: s3_client,
        dumper: ->(_path) { raise "pg_dump blew up" }
      ).call
    end.to raise_error(RuntimeError, /pg_dump blew up/)

    latest = BackupRun.newest_first.first
    expect(latest).to be_failed
    expect(latest.error_message).to include("pg_dump blew up")
  end

  it "marks the BackupRun failed if uploading to S3 fails" do
    config = DatabaseBackup::Config.new(env: valid_env, rails_env: "staging")
    s3_client = Aws::S3::Client.new(stub_responses: true)
    s3_client.stub_responses(:put_object, Aws::S3::Errors::ServiceError.new(nil, "S3 unreachable"))

    expect do
      described_class.new(
        config: config,
        db_config: db_config,
        s3_client: s3_client,
        dumper: ->(path) { File.binwrite(path, "PGDMP-TEST-DATA") }
      ).call
    end.to raise_error(Aws::S3::Errors::ServiceError, /S3 unreachable/)

    latest = BackupRun.newest_first.first
    expect(latest).to be_failed
    expect(latest.error_message).to include("S3 unreachable")
  end
end
