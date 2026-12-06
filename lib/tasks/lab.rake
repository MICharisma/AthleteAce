# frozen_string_literal: true

namespace :lab do
  desc "Seed an Oaken scenario case (happy_path, adversarial, layout_stress) into the active dev database"
  task :seed, [ :profile ] => :environment do |_task, args|
    abort "lab:seed only runs in RAILS_ENV=development" unless Rails.env.development?

    profile = args[:profile].to_s.strip
    abort "Specify a profile: happy_path, adversarial, or layout_stress" unless %w[happy_path adversarial layout_stress].include?(profile)

    oaken_path = Rails.root.join("db/oaken").to_s
    Oaken.loader.lookup_paths.replace([ oaken_path ])
    Oaken.seed("cases/#{profile}")
    puts "Seeded Oaken `cases/#{profile}` into #{ActiveRecord::Base.connection_db_config.database} (SCENARIO_SEED=#{ENV['SCENARIO_SEED'] || 'default'})."
  end

  desc "Print scenario telemetry and adversarial leak/sanitization scorecard for the active dev database"
  task scorecard: :environment do
    db_name = ActiveRecord::Base.connection_db_config.database
    reviewer = Ace.where(admin: true).first || Ace.where(moderator: true).first
    queue = reviewer ? MixingBoard::Queue.page(actor: reviewer).total : nil
    xss_probe = Spectrum.where("name LIKE ?", "%<script>%").pluck(:name)
    html_escaped = xss_probe.all? { |val| ERB::Util.html_escape(val) != val && !ERB::Util.html_escape(val).include?("<script>") }

    metrics = {
      database: db_name,
      players: Player.count,
      teams: Team.count,
      quests: Quest.count,
      quests_pending: Quest.where(moderation_status: "pending").count,
      spectrums: Spectrum.count,
      spectrums_pending: Spectrum.where(moderation_status: "pending").count,
      shout_outs: ShoutOut.count,
      shout_outs_pending: ShoutOut.where(moderation_status: "pending").count,
      payment_receipts: PaymentReceipt.count,
      open_shout_out_reports: ShoutOutReport.open.count,
      open_content_reports: MixingBoard::Report.open.count,
      open_escalations: MixingBoard::Escalation.open.count,
      posting_warnings: PostingWarning.count,
      active_mutes: Mute.active.count,
      moderation_queue_total: queue,
      overdue_pending_quests_gt_48h: Quest.where(moderation_status: "pending").where("created_at < ?", 48.hours.ago).count,
      overdue_pending_shout_outs_gt_24h: ShoutOut.where(moderation_status: "pending").where("created_at < ?", 24.hours.ago).count,
      xss_payloads_present: xss_probe.size,
      erb_html_escape_safe: html_escaped
    }

    puts JSON.pretty_generate(metrics)
  end
end
