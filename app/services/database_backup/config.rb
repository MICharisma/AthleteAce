# frozen_string_literal: true

module DatabaseBackup
  # Reads BACKUP_* environment settings and builds the S3-compatible bucket client.
  class Config
    class ConfigurationError < StandardError; end

    REQUIRED_KEYS = %w[
      BACKUP_BUCKET
      BACKUP_ENDPOINT
      BACKUP_ACCESS_KEY_ID
      BACKUP_SECRET_ACCESS_KEY
    ].freeze

    DEFAULT_REGION = "auto"
    DEFAULT_RETENTION_DAILY = 7
    DEFAULT_RETENTION_WEEKLY = 4
    DEFAULT_RETENTION_MONTHLY = 6
    DEFAULT_STALE_AFTER_HOURS = 36

    attr_reader :bucket, :endpoint, :region, :access_key_id, :secret_access_key,
      :prefix, :retention, :stale_after_hours

    def initialize(env: ENV, rails_env: Rails.env)
      @env = env
      @rails_env = rails_env.to_s
      @bucket = fetch_stripped("BACKUP_BUCKET")
      @endpoint = fetch_stripped("BACKUP_ENDPOINT")
      @region = fetch_stripped("BACKUP_REGION") || DEFAULT_REGION
      @access_key_id = fetch_stripped("BACKUP_ACCESS_KEY_ID")
      @secret_access_key = fetch_stripped("BACKUP_SECRET_ACCESS_KEY")
      @prefix = normalize_prefix(fetch_stripped("BACKUP_PREFIX"))
      @force_path_style = %w[true 1 yes].include?(fetch_stripped("BACKUP_FORCE_PATH_STYLE")&.downcase)
      @retention = {
        daily: parse_integer("BACKUP_RETENTION_DAILY", DEFAULT_RETENTION_DAILY, minimum: 1),
        weekly: parse_integer("BACKUP_RETENTION_WEEKLY", DEFAULT_RETENTION_WEEKLY, minimum: 0),
        monthly: parse_integer("BACKUP_RETENTION_MONTHLY", DEFAULT_RETENTION_MONTHLY, minimum: 0)
      }.freeze
      @stale_after_hours = parse_integer("BACKUP_STALE_AFTER_HOURS", DEFAULT_STALE_AFTER_HOURS, minimum: 1)
    end

    def force_path_style?
      @force_path_style
    end

    def missing_required_keys
      REQUIRED_KEYS.select { |key| fetch_stripped(key).nil? }
    end

    def configured?
      missing_required_keys.empty?
    end

    def partially_configured?
      missing = missing_required_keys.size
      missing.positive? && missing < REQUIRED_KEYS.size
    end

    def validate!
      return self if configured?

      raise ConfigurationError, "Missing required backup env vars: #{missing_required_keys.join(', ')}"
    end

    def s3_client
      validate!
      require "aws-sdk-s3"

      Aws::S3::Client.new(
        endpoint: endpoint,
        region: region,
        access_key_id: access_key_id,
        secret_access_key: secret_access_key,
        force_path_style: force_path_style?,
        request_checksum_calculation: "when_required",
        response_checksum_validation: "when_required"
      )
    end

    private

    def fetch_stripped(key)
      value = @env[key].to_s.strip
      value.empty? ? nil : value
    end

    def normalize_prefix(raw)
      cleaned = raw.to_s.gsub(%r{\A/+|/+\z}, "")
      cleaned.empty? ? "pg/#{@rails_env}" : cleaned
    end

    def parse_integer(key, default, minimum:)
      raw = fetch_stripped(key)
      parsed = raw ? Integer(raw, 10, exception: false) : nil
      [ parsed || default, minimum ].max
    end
  end
end
