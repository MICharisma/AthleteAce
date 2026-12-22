class Admin::Dashboard < ApplicationComponent
  register_value_helper :number_with_delimiter
  register_value_helper :number_to_percentage
  register_value_helper :number_to_human_size
  register_value_helper :truncate

  def initialize(overview)
    @overview = overview
  end

  def heading
    if StageDirection::Staging.enabled?
      nav(aria: { label: "Staging reports" }) do
        a(href: "/admin/reports/coverage") { "Coverage" }
        plain " · "
        a(href: "/admin/reports/behaviors") { "Behavior inventory" }
      end
    end
    render PageHeading.new("Overview", eyebrow: "Admin") do
      p(class: "round-caption") { "As of #{@overview.as_of.strftime('%B %-d, %Y · %H:%M:%S')} UTC · today so far" }
    end
  end

  def today
    section(class: "shell-overview admin-today", aria: { label: "Today and open cases" }) do
      metric "Cash purchases today", usd(@overview.cash_today), key: "cash"
      metric "New accounts today", number_with_delimiter(@overview.new_aces_today), key: "accounts" do
        account_comparison
      end
      metric "Review events today", number_with_delimiter(@overview.review_total), key: "reviews"
      metric "Open escalations", number_with_delimiter(@overview.escalation_count), key: "escalations"
    end
  end

  def totals(aces:, players:, teams:, pending:)
    section(class: "shell-overview", aria: { label: "Application totals" }) do
      metric "Aces", number_with_delimiter(aces)
      metric "Players", number_with_delimiter(players)
      metric "Teams", number_with_delimiter(teams)
      metric "Waiting review", number_with_delimiter(pending)
    end
  end

  def shortcuts
    div(class: "page-actions") do
      link_to "People", admin_people_path, class: "tool-button"
      link_to "Escalations", escalations_path, class: "tool-button"
      link_to "Shout-out revenue", shout_out_revenue_path, class: "tool-button"
      link_to "Sports data", admin_catalog_records_path, class: "tool-button"
      link_to "Content catalog", admin_content_catalog_path, class: "tool-button"
      link_to "Figure claims", admin_figure_claims_path, class: "tool-button"
      link_to "Moderation oversight", admin_moderation_oversight_path, class: "tool-button"
      link_to "Review queue", moderation_path, class: "tool-button"
    end
  end

  def cash_purchases
    panel "cash", "Cash purchases · last 14 days", classes: "admin-cash" do
      p do
        plain usd(@overview.cash_total)
        plain " · "
        plain @overview.cash_daily.keys.first.to_s
        plain " to "
        plain @overview.today.to_s
        plain " · UTC"
      end
      p(class: "round-caption") { "Verified purchases recorded when credit was added. Spending that credit is not another cash payment. Today is incomplete." }
      maximum = [ @overview.cash_daily.values.max, 1 ].max
      ol(class: "admin-cash-days") do
        @overview.cash_daily.each do |date, cents|
          li("data-cash-date": date.to_s) do
            time(datetime: date.to_s) do
              plain date.strftime("%b %-d")
              plain " · today" if date == @overview.today
            end
            div(class: "admin-cash-track", "aria-hidden": "true") do
              span(style: "width: #{(cents.fdiv(maximum) * 100).round(2)}%")
            end
            span { usd(cents) }
          end
        end
      end
    end
  end

  def review_events
    panel "review", "Recorded review events today" do
      p(class: "round-caption") { "Approvals, rejections, hides, reopenings and formal overturns with a recorded prior state. Excludes submissions and trusted creation. These are events, not unique posts or a speed ranking." }
      if @overview.review_counts.any?
        ul(class: "admin-review-counts") do
          @overview.review_counts.sort_by { |actor_id, count| [ -count, actor_id || 0 ] }.each do |actor_id, count|
            li do
              span { @overview.reviewers[actor_id]&.public_name || "System or deleted account" }
              whitespace
              strong { pluralize count, "event" }
            end
          end
        end
      else
        p { "No recorded review events today." }
      end
      link_to "Decision log", moderation_log_path, class: "tool-button"
    end
  end

  def moderation_health
    panel "health", "Moderation health", classes: "admin-moderation-health" do
      div(class: "admin-health-grid") do
        overturn_rate @overview.overturn_rate
        overdue_reviews
      end
      ul(class: "admin-target-list") { @overview.pending_targets.each { |row| review_target row } }
      p(class: "round-caption") { "Internal review benchmarks only (24h funded shout-outs, 48h proposals); not public SLAs." }
      link_to "Full oversight report", admin_moderation_oversight_path, class: "tool-button"
    end
  end

  def database_backups
    backup = @overview.backup_health
    panel "backup", "Database backups", classes: "admin-backup-health" do
      div(class: "admin-health-grid") do
        backup_status backup
        last_backup backup[:latest_success]
      end
      retention = backup.fetch(:retention)
      p(class: "round-caption") do
        plain "Retention: #{retention[:daily]} daily · #{retention[:weekly]} weekly · #{retention[:monthly]} monthly · Restores are CLI-only."
      end
    end
  end

  def open_escalations
    panel "escalation", "Open escalations" do
      p(class: "round-caption") { "Oldest first, showing up to five cases you can view. Your own submissions and account cases are excluded. Some cases need a different admin to resolve." }
      if @overview.escalations.any?
        ul(class: "admin-escalation-list") do
          @overview.escalations.each do |escalation|
            li do
              div do
                h3 { escalation.subject_label }
                p(class: "round-caption") do
                  plain escalation.subject_type
                  plain " · "
                  plain escalation.created_at.utc.strftime("%b %-d, %H:%M UTC")
                end
              end
              link_to "View case", escalation_path(escalation), class: "tool-button"
            end
          end
        end
      else
        p { "No open escalations you can view." }
      end
      link_to "All escalations", escalations_path, class: "tool-link"
    end
  end

  private

  def metric(label, value, key: nil)
    div(class: "round-panel") do
      p(class: "eyebrow") { label }
      strong(data: { overview: key }) { value }
      yield if block_given?
    end
  end

  def panel(key, label, classes: nil)
    id = "admin-#{key}-title"
    section(class: [ "round-panel", classes ].compact, aria: { labelledby: id }) do
      h2(id: id, class: "profile-section-title") { label }
      yield
    end
  end

  def health_metric(key, label, value)
    div(class: "admin-health-metric") do
      p(class: "eyebrow") { label }
      strong(data: { overview: key }) { value }
      p(class: "round-caption") { yield }
    end
  end

  def account_comparison
    p(class: "round-caption", "data-overview": "accounts-comparison") do
      plain "Yesterday "
      plain number_with_delimiter(@overview.new_aces_yesterday)
      plain " · 7d "
      plain number_with_delimiter(@overview.new_aces_last_7_days)
      plain " vs prior 7d "
      plain number_with_delimiter(@overview.new_aces_prior_7_days)
    end
  end

  def overturn_rate(overturns)
    rate = overturns[:rate] ? number_to_percentage(overturns[:rate] * 100, precision: 1) : "Not recorded"
    health_metric "overturn-rate", "Overturn rate · last 30 days", rate do
      plain "#{overturns[:overturned]} of #{overturns[:reviewed]} decisions overturned."
      if overturns[:recorded_in_range].positive?
        whitespace
        link_to pluralize(overturns[:recorded_in_range], "overturn"), moderation_log_path(**@overview.oversight_filters.merge(decision_action: "overturn")), class: "tool-link"
        plain " recorded in range."
      end
    end
  end

  def overdue_reviews
    health_metric "overdue", "Past internal review target", number_with_delimiter(@overview.overdue_pending_total) do
      plain "#{number_with_delimiter(@overview.pending_queue_total)} pending across queue types."
    end
  end

  def review_target(row)
    li(data: { target_type: row[:type].to_s }) do
      span do
        if row[:pending].positive?
          link_to row[:type].pluralize, moderation_path(item_type: row[:type]), class: "tool-link"
        else
          plain row[:type].pluralize
        end
        plain " · #{row[:target_hours]}h target"
      end
      span(class: "admin-target-counts") { "#{row[:pending]} waiting · #{row[:overdue]} past target" }
    end
  end

  def backup_status(backup)
    backup_labels = { healthy: "Healthy", stale: "Stale", failed: "Failed", not_recorded: "Not recorded", not_configured: "Not configured" }
    health_metric "backup-status", "Backup status", backup_labels.fetch(backup[:state]) do
      if backup[:state] == :failed && backup[:latest_run]&.error_message.present?
        plain truncate(backup[:latest_run].error_message, length: 120)
      elsif !backup[:configured]
        plain "Set BACKUP_BUCKET credentials to enable nightly backups."
      else
        plain "Daily at 04:15 UTC · stale after "
        plain backup[:stale_after_hours]
        plain "h"
      end
    end
  end

  def last_backup(last_backup)
    date = last_backup ? "#{last_backup.finished_at.utc.strftime("%b %-d, %Y · %H:%M")} UTC" : "None recorded"
    health_metric "last-backup", "Last verified backup", date do
      if last_backup
        plain last_backup.byte_size ? number_to_human_size(last_backup.byte_size) : "Size unknown"
        if last_backup.retained_count
          plain " · "
          plain last_backup.retained_count
          plain " retained"
        end
      else
        plain "No completed backup run recorded yet."
      end
    end
  end
end
