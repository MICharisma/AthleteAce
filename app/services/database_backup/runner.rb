# frozen_string_literal: true

require "digest"
require "fileutils"
require "open3"
require "tmpdir"

module DatabaseBackup
  # Creates a compressed PostgreSQL custom dump, uploads it to the backup bucket,
  # enforces GFS retention, and records a BackupRun audit row.
  class Runner
    def initialize(
      config: Config.new,
      trigger: "scheduled",
      db_config: ActiveRecord::Base.connection_db_config,
      s3_client: nil,
      dumper: nil,
      now: -> { Time.current }
    )
      @config = config
      @trigger = trigger.to_s
      @db_config = db_config
      @s3_client = s3_client
      @dumper = dumper
      @now = now
    end

    def call
      started_at = @now.call
      database_name = db_settings[:database].to_s

      if !@config.configured? && !@config.partially_configured?
        return BackupRun.create!(
          status: "skipped",
          trigger: @trigger,
          database_name: database_name,
          started_at: started_at,
          finished_at: @now.call,
          error_message: "BACKUP_BUCKET not configured"
        )
      end

      if @config.partially_configured?
        message = "Missing required backup env vars: #{@config.missing_required_keys.join(', ')}"
        BackupRun.create!(
          status: "failed",
          trigger: @trigger,
          database_name: database_name,
          bucket: @config.bucket,
          started_at: started_at,
          finished_at: @now.call,
          error_message: message
        )
        raise Config::ConfigurationError, message
      end

      run = BackupRun.create!(
        status: "running",
        trigger: @trigger,
        database_name: database_name,
        bucket: @config.bucket,
        started_at: started_at
      )

      execute_backup(run, database_name, started_at)
    end

    def list_objects
      client = @s3_client || @config.s3_client
      list_prefix_objects(client)
    end

    private

    def execute_backup(run, database_name, started_at)
      client = @s3_client || @config.s3_client
      object_key = build_object_key(database_name, started_at)

      Dir.mktmpdir("athleteace-backup") do |tmpdir|
        dump_path = File.join(tmpdir, File.basename(object_key))
        dump_to(dump_path)

        byte_size = File.size(dump_path)
        checksum_sha256 = Digest::SHA256.file(dump_path).hexdigest

        upload_dump(client, dump_path, object_key, checksum_sha256, database_name)
        plan = enforce_retention(client, object_key)

        run.update!(
          status: "succeeded",
          object_key: object_key,
          byte_size: byte_size,
          checksum_sha256: checksum_sha256,
          pruned_count: plan[:delete].size,
          retained_count: plan[:keep].size,
          finished_at: @now.call
        )
      end

      run
    rescue => error
      run.update!(
        status: "failed",
        finished_at: @now.call,
        error_message: error.message.to_s.truncate(1000)
      )
      raise
    end

    def build_object_key(database_name, started_at)
      safe_name = database_name.gsub(/[^a-zA-Z0-9._-]+/, "_")
      safe_name = "database" if safe_name.empty?
      filename = "#{safe_name}_#{started_at.utc.strftime('%Y%m%d_%H%M%SZ')}.dump"
      "#{@config.prefix}/#{filename}"
    end

    def dump_to(dump_path)
      if @dumper
        @dumper.call(dump_path)
      else
        run_pg_dump(dump_path)
      end

      raise "Backup dump file was missing or empty" unless File.exist?(dump_path) && File.size(dump_path).positive?
    end

    def run_pg_dump(dump_path)
      pg_env = pg_environment
      _stdout, stderr, status = Open3.capture3(
        pg_env,
        "pg_dump",
        "--format=custom",
        "--compress=9",
        "--no-owner",
        "--no-acl",
        "--file",
        dump_path
      )
      return if status.success?

      sanitized = sanitize_error(stderr, pg_env["PGPASSWORD"])
      raise "pg_dump failed (#{status.exitstatus}): #{sanitized}"
    end

    def upload_dump(client, dump_path, object_key, checksum_sha256, database_name)
      File.open(dump_path, "rb") do |io|
        client.put_object(
          bucket: @config.bucket,
          key: object_key,
          body: io,
          content_type: "application/octet-stream",
          metadata: {
            "sha256" => checksum_sha256,
            "rails-env" => Rails.env,
            "database" => database_name
          }
        )
      end
    end

    def enforce_retention(client, current_key)
      objects = list_prefix_objects(client)
      plan = Retention.plan(objects, **@config.retention, protect_keys: [ current_key ])

      plan[:delete].each do |key|
        client.delete_object(bucket: @config.bucket, key: key)
      end

      plan
    end

    def list_prefix_objects(client)
      prefix = "#{@config.prefix}/"
      items = []
      token = nil

      loop do
        response = client.list_objects_v2(bucket: @config.bucket, prefix: prefix, continuation_token: token)
        response.contents.each do |object|
          items << { key: object.key, last_modified: object.last_modified, size: object.size }
        end
        break unless response.is_truncated

        token = response.next_continuation_token
      end

      items
    end

    def pg_environment
      settings = db_settings
      env = {}
      env["PGHOST"] = settings[:host].to_s if settings[:host].present?
      env["PGPORT"] = settings[:port].to_s if settings[:port].present?
      env["PGUSER"] = settings[:username].to_s if settings[:username].present?
      env["PGPASSWORD"] = settings[:password].to_s if settings[:password].present?
      env["PGDATABASE"] = settings[:database].to_s if settings[:database].present?
      env["PGSSLMODE"] = settings[:sslmode].to_s if settings[:sslmode].present?
      env
    end

    def db_settings
      @db_settings ||= @db_config.configuration_hash.transform_keys(&:to_sym)
    end

    def sanitize_error(stderr, password)
      message = stderr.to_s.strip
      message = message.gsub(password, "[FILTERED]") if password.present?
      message.empty? ? "no stderr output" : message
    end
  end
end
