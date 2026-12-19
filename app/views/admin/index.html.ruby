output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Admin overview"
  html.header(class: "browse-header") do
    html.div do
      html.p(class: "eyebrow") { "Admin" }
      html.h1(class: "page-title") { "Overview" }
      html.p(class: "round-caption") do
        html.plain "As of "
        concat @overview.as_of.strftime("%B %-d, %Y · %H:%M:%S")
        html.plain " UTC · today so far"
      end
    end
  end
  html.section(class: "shell-overview admin-today", "aria-label": "Today and open cases") do
    [["Cash purchases today", number_to_currency(@overview.cash_today / 100.to_d), "cash"], ["New accounts today", number_with_delimiter(@overview.new_aces_today), "accounts"], ["Review events today", number_with_delimiter(@overview.review_total), "reviews"], ["Open escalations", number_with_delimiter(@overview.escalation_count), "escalations"]].each do |label, value, key|
      html.div(class: "round-panel") do
        html.p(class: "eyebrow") { label }
        html.strong("data-overview": key.to_s) { value }
        if key == "accounts"
          html.p(class: "round-caption", "data-overview": "accounts-comparison") do
            html.plain "Yesterday "
            concat number_with_delimiter(@overview.new_aces_yesterday)
            html.plain " · 7d "
            concat number_with_delimiter(@overview.new_aces_last_7_days)
            html.plain " vs prior 7d "
            concat number_with_delimiter(@overview.new_aces_prior_7_days)
          end
        end
      end
    end
  end
  html.section(class: "shell-overview", "aria-label": "Application totals") do
    [["Aces", @ace_count], ["Players", @player_count], ["Teams", @team_count], ["Waiting review", shell_pending_count]].each do |label, count|
      html.div(class: "round-panel") do
        html.p(class: "eyebrow") { label }
        html.strong { number_with_delimiter(count) }
      end
    end
  end
  html.div(class: "page-actions") do
    concat link_to "People", admin_people_path, class: "tool-button"
    concat link_to "Escalations", escalations_path, class: "tool-button"
    concat link_to "Shout-out revenue", shout_out_revenue_path, class: "tool-button"
    concat link_to "Sports data", admin_catalog_records_path, class: "tool-button"
    concat link_to "Content catalog", admin_content_catalog_path, class: "tool-button"
    concat link_to "Figure claims", admin_figure_claims_path, class: "tool-button"
    concat link_to "Moderation oversight", admin_moderation_oversight_path, class: "tool-button"
    concat link_to "Review queue", moderation_path, class: "tool-button"
  end
  html.section(class: "round-panel admin-cash", "aria-labelledby": "admin-cash-title") do
    html.h2(id: "admin-cash-title", class: "profile-section-title") { "Cash purchases · last 14 days" }
    html.p do
      concat number_to_currency(@overview.cash_total / 100.to_d)
      html.plain " · "
      concat @overview.cash_daily.keys.first
      html.plain " to "
      concat @overview.today
      html.plain " · UTC"
    end
    html.p(class: "round-caption") { "Verified purchases recorded when credit was added. Spending that credit is not another cash payment. Today is incomplete." }
    maximum = [@overview.cash_daily.values.max, 1].max
    html.ol(class: "admin-cash-days") do
      @overview.cash_daily.each do |date, cents|
        html.li("data-cash-date": date.to_s) do
          html.time(datetime: date.to_s) do
            concat date.strftime("%b %-d")
            concat " · today" if date == @overview.today
          end
          html.div(class: "admin-cash-track", "aria-hidden": "true") do
            html.span(style: "width: #{(cents.fdiv(maximum) * 100).round(2)}%")
          end
          html.span { number_to_currency(cents / 100.to_d) }
        end
      end
    end
  end
  html.section(class: "round-panel", "aria-labelledby": "admin-review-title") do
    html.h2(id: "admin-review-title", class: "profile-section-title") { "Recorded review events today" }
    html.p(class: "round-caption") { "Approvals, rejections, hides, reopenings and formal overturns with a recorded prior state. Excludes submissions and trusted creation. These are events, not unique posts or a speed ranking." }
    if @overview.review_counts.any?
      html.ul(class: "admin-review-counts") do
        @overview.review_counts.sort_by { |actor_id, count| [-count, actor_id || 0] }.each do |actor_id, count|
          html.li do
            html.span { @overview.reviewers[actor_id]&.public_name || "System or deleted account" }
            html.whitespace
            html.strong { pluralize count, "event" }
          end
        end
      end
    else
      html.p { "No recorded review events today." }
    end
    concat link_to "Decision log", moderation_log_path, class: "tool-button"
  end
  overturns = @overview.overturn_rate
  html.section(class: "round-panel admin-moderation-health", "aria-labelledby": "admin-health-title") do
    html.h2(id: "admin-health-title", class: "profile-section-title") { "Moderation health" }
    html.div(class: "admin-health-grid") do
      html.div(class: "admin-health-metric") do
        html.p(class: "eyebrow") { "Overturn rate · last 30 days" }
        html.strong("data-overview": "overturn-rate") { overturns[:rate] ? number_to_percentage(overturns[:rate] * 100, precision: 1) : "Not recorded" }
        html.p(class: "round-caption") do
          concat overturns[:overturned]
          html.plain " of "
          concat overturns[:reviewed]
          html.plain " decisions overturned."
          if overturns[:recorded_in_range].positive?
            html.whitespace
            concat link_to pluralize(overturns[:recorded_in_range], "overturn"), moderation_log_path(**@overview.oversight_filters.merge(decision_action: "overturn")), class: "tool-link"
            html.plain " recorded in range."
          end
        end
      end
      html.div(class: "admin-health-metric") do
        html.p(class: "eyebrow") { "Past internal review target" }
        html.strong("data-overview": "overdue") { number_with_delimiter(@overview.overdue_pending_total) }
        html.p(class: "round-caption") do
          concat number_with_delimiter(@overview.pending_queue_total)
          html.plain " pending across queue types."
        end
      end
    end
    html.ul(class: "admin-target-list") do
      @overview.pending_targets.each do |row|
        html.li("data-target-type": (row[:type]).to_s) do
          html.span do
            concat row[:pending].positive? ? link_to(row[:type].pluralize, moderation_path(item_type: row[:type]), class: "tool-link") : row[:type].pluralize
            html.plain " · "
            concat row[:target_hours]
            html.plain "h target"
          end
          html.span(class: "admin-target-counts") do
            concat row[:pending]
            html.plain " waiting · "
            concat row[:overdue]
            html.plain " past target"
          end
        end
      end
    end
    html.p(class: "round-caption") { "Internal review benchmarks only (24h funded shout-outs, 48h proposals); not public SLAs." }
    concat link_to "Full oversight report", admin_moderation_oversight_path, class: "tool-button"
  end
  backup = @overview.backup_health
  backup_labels = { healthy: "Healthy", stale: "Stale", failed: "Failed", not_recorded: "Not recorded", not_configured: "Not configured" }
  html.section(class: "round-panel admin-backup-health", "aria-labelledby": "admin-backup-title") do
    html.h2(id: "admin-backup-title", class: "profile-section-title") { "Database backups" }
    html.div(class: "admin-health-grid") do
      html.div(class: "admin-health-metric") do
        html.p(class: "eyebrow") { "Backup status" }
        html.strong("data-overview": "backup-status") { backup_labels.fetch(backup[:state]) }
        html.p(class: "round-caption") do
          if backup[:state] == :failed && backup[:latest_run]&.error_message.present?
            concat truncate(backup[:latest_run].error_message, length: 120)
          elsif !backup[:configured]
            html.plain "Set BACKUP_BUCKET credentials to enable nightly backups."
          else
            html.plain "Daily at 04:15 UTC · stale after "
            concat backup[:stale_after_hours]
            html.plain "h"
          end
        end
      end
      html.div(class: "admin-health-metric") do
        html.p(class: "eyebrow") { "Last verified backup" }
        last_backup = backup[:latest_success]
        html.strong("data-overview": "last-backup") { last_backup ? "#{last_backup.finished_at.utc.strftime("%b %-d, %Y · %H:%M")} UTC" : "None recorded" }
        html.p(class: "round-caption") do
          if last_backup
            concat last_backup.byte_size ? number_to_human_size(last_backup.byte_size) : "Size unknown"
            if last_backup.retained_count
              html.plain " · "
              concat last_backup.retained_count
              html.plain " retained"
            end
          else
            html.plain "No completed backup run recorded yet."
          end
        end
      end
    end
    html.p(class: "round-caption") do
      html.plain "Retention: "
      concat backup[:retention][:daily]
      html.plain " daily · "
      concat backup[:retention][:weekly]
      html.plain " weekly · "
      concat backup[:retention][:monthly]
      html.plain " monthly · Restores are CLI-only."
    end
  end
  html.section(class: "round-panel", "aria-labelledby": "admin-escalation-title") do
    html.h2(id: "admin-escalation-title", class: "profile-section-title") { "Open escalations" }
    html.p(class: "round-caption") { "Oldest first, showing up to five cases you can view. Your own submissions and account cases are excluded. Some cases need a different admin to resolve." }
    if @overview.escalations.any?
      html.ul(class: "admin-escalation-list") do
        @overview.escalations.each do |escalation|
          html.li do
            html.div do
              html.h3 { escalation.subject_label }
              html.p(class: "round-caption") do
                concat escalation.subject_type
                html.plain " · "
                concat escalation.created_at.utc.strftime("%b %-d, %H:%M UTC")
              end
            end
            concat link_to "View case", escalation_path(escalation), class: "tool-button"
          end
        end
      end
    else
      html.p { "No open escalations you can view." }
    end
    concat link_to "All escalations", escalations_path, class: "tool-link"
  end
end
