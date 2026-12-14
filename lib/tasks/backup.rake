# frozen_string_literal: true

namespace :backup do
  desc "Create a compressed PostgreSQL backup, upload it to BACKUP_BUCKET, and prune per GFS retention"
  task run: :environment do
    run = DatabaseBackup::Runner.new(trigger: "manual").call
    if run.skipped?
      puts "Backup skipped: #{run.error_message}"
    else
      size_kb = (run.byte_size.to_f / 1024).round(1)
      puts "Backup #{run.status}: #{run.object_key} (#{size_kb} KB, sha256=#{run.checksum_sha256}, pruned=#{run.pruned_count}, retained=#{run.retained_count})"
    end
  end

  desc "List backups stored in BACKUP_BUCKET under BACKUP_PREFIX"
  task list: :environment do
    config = DatabaseBackup::Config.new
    unless config.configured?
      puts "Backup bucket not configured (missing: #{config.missing_required_keys.join(', ')})"
      next
    end

    objects = DatabaseBackup::Runner.new(config: config).list_objects.sort_by { |item| item[:key] }.reverse
    if objects.empty?
      puts "No backups found under #{config.bucket}/#{config.prefix}/"
    else
      objects.each do |item|
        size_kb = (item[:size].to_f / 1024).round(1)
        modified = item[:last_modified]&.utc&.strftime("%Y-%m-%d %H:%M:%S UTC") || "unknown"
        puts "#{modified}  #{size_kb} KB  #{item[:key]}"
      end
    end
  end

  desc "Show latest BackupRun status and last successful backup age"
  task status: :environment do
    config = DatabaseBackup::Config.new
    latest = BackupRun.newest_first.first
    latest_success = BackupRun.succeeded.newest_first.first

    puts "Configured: #{config.configured?} (prefix=#{config.prefix}, stale_after=#{config.stale_after_hours}h)"
    if latest
      puts "Latest run: #{latest.status} (#{latest.trigger}) at #{latest.started_at.utc.strftime('%Y-%m-%d %H:%M:%S UTC')}"
      puts "Latest error: #{latest.error_message}" if latest.failed? && latest.error_message.present?
    else
      puts "Latest run: none recorded"
    end

    if latest_success
      age_hours = ((Time.current - latest_success.finished_at) / 1.hour).round(1)
      puts "Last success: #{latest_success.object_key} (#{latest_success.byte_size} bytes, #{age_hours}h ago, retained=#{latest_success.retained_count})"
    else
      puts "Last success: none recorded"
    end
  end
end
