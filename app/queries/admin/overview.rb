module Admin
  class Overview
    attr_reader :as_of, :today, :cash_daily, :new_aces_today, :new_aces_yesterday,
      :new_aces_last_7_days, :new_aces_prior_7_days, :review_counts, :reviewers,
      :escalation_count, :escalations, :overturn_rate, :oversight_filters, :pending_targets,
      :backup_health

    def initialize(admin:, now: Time.current, backup_config: DatabaseBackup::Config.new)
      @as_of = now.utc
      @today = @as_of.to_date
      today_start = Time.utc(today.year, today.month, today.day)
      today_range = today_start..@as_of
      yesterday_start = today_start - 1.day
      last_7_start = today_start - 6.days
      prior_7_start = today_start - 13.days
      revenue = ShoutOutRevenue.new(days: "30", now: @as_of)
      @cash_daily = revenue.daily.to_a.last(14).to_h.transform_values { |row| row.fetch("purchase") }
      @new_aces_today = Ace.where(created_at: today_range).count
      @new_aces_yesterday = Ace.where(created_at: yesterday_start...today_start).count
      @new_aces_last_7_days = Ace.where(created_at: last_7_start..@as_of).count
      @new_aces_prior_7_days = Ace.where(created_at: prior_7_start...last_7_start).count
      @review_counts = MixingBoard::Decision.review_transitions.where(created_at: today_range).group(:actor_id).count
      @reviewers = Ace.where(id: @review_counts.keys.compact).index_by(&:id)
      visible_cases = MixingBoard::Escalation.visible_to(admin).open
      @escalation_count = visible_cases.count
      @escalations = visible_cases.order(:created_at, :id).limit(5)
      oversight = Admin::ModerationOversight.new(now: @as_of)
      @overturn_rate = oversight.overturn_rate
      @oversight_filters = oversight.log.filters
      @pending_targets = Moderation::Policy::QUEUE_TYPES.map do |type_name, model|
        reg = MixingBoard.configuration.subject_for(model)
        scope = model.where(moderation_status: "pending").where(created_at: ..@as_of)
        scope = reg.queue_scope.call(scope) if reg&.queue_scope
        scope = scope.where.not(id: MixingBoard::Escalation.open.where(subject_type: type_name).select(:subject_id))
        target = Moderation::Policy.turnaround_target_for(type_name)
        {
          type: type_name,
          target_hours: (target / 1.hour).to_i,
          pending: scope.count,
          overdue: scope.where(created_at: ..(@as_of - target)).count
        }
      end
      @backup_health = build_backup_health(backup_config)
    end

    def cash_today
      cash_daily.fetch(today)
    end

    def cash_total
      cash_daily.values.sum
    end

    def review_total
      review_counts.values.sum
    end

    def overdue_pending_total
      pending_targets.sum { |row| row[:overdue] }
    end

    def pending_queue_total
      pending_targets.sum { |row| row[:pending] }
    end

    private

    def build_backup_health(config)
      latest_run = BackupRun.newest_first.first
      latest_success = BackupRun.succeeded.where.not(finished_at: nil).newest_first.first
      state = backup_health_state(config, latest_run, latest_success)

      {
        configured: config.configured?,
        state: state,
        latest_run: latest_run,
        latest_success: latest_success,
        stale_after_hours: config.stale_after_hours,
        retention: config.retention
      }
    end

    def backup_health_state(config, latest_run, latest_success)
      return :failed if latest_run&.failed?
      if latest_success.present?
        age = @as_of - latest_success.finished_at.utc
        return age <= config.stale_after_hours.hours ? :healthy : :stale
      end

      config.configured? ? :not_recorded : :not_configured
    end
  end
end
