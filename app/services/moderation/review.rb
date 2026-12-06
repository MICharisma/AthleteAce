module Moderation
  class Review
    class Conflict < StandardError; end
    class Forbidden < StandardError; end
    ACTIONS = { "approve" => "approved", "reject" => "rejected", "hide" => "hidden", "reopen" => "pending" }.freeze

    def self.call(record:, actor:, action:, revision:, status:, reason: nil, escalation: nil, disposition: nil)
      raise Forbidden, "Review requires a moderator or admin." unless actor.can_moderate?
      raise Forbidden, "Another reviewer must decide your submission." if record.created_by_id == actor.id
      destination = ACTIONS.fetch(action) { raise ArgumentError, "Unknown review action" }
      raise ArgumentError, "Give a reason for this decision." if %w[reject hide].include?(action) && reason.blank?
      raise ArgumentError, "The reason is too long." if reason.to_s.length > 2000

      record.with_lock(requires_new: true) do
        open_escalation = ModerationEscalation.open.find_by(subject: record)
        if open_escalation && (!actor.admin? || escalation&.id != open_escalation.id)
          raise Forbidden, "This submission is escalated. An admin must resolve it through Escalations."
        end
        if record.is_a?(ShoutOut) && action == "hide" && record.shout_out_reports.open.where(reporter_id: actor.id).exists?
          raise Forbidden, "Another reviewer must decide your report."
        end
        if record.moderation_revision != revision || record.moderation_status != status
          raise Conflict, "This item changed or another reviewer already decided it. Reload before reviewing."
        end
        allowed = case action
        when "approve", "reject" then %w[pending]
        when "hide" then %w[approved]
        when "reopen" then %w[rejected hidden]
        end
        raise Conflict, "This action does not apply to the current status." unless allowed.include?(record.moderation_status)
        if action == "approve" && record.is_a?(Highlight) && (!record.quest.approved? || !record.achievement.approved?)
          raise Conflict, "Approve the linked quest and achievement first."
        end
        record.settle_review!(action) if record.is_a?(ShoutOut)
        previous = record.moderation_status
        record.update!(moderation_status: destination)
        decision_action = action == "reopen" ? "reopened" : destination
        chosen_disposition = disposition || disposition_for(action)
        decision = record.moderation_decisions.create!(
          actor: actor,
          actor_type: "Ace",
          actor_kind: "human",
          decision_mode: "human",
          action: decision_action,
          from_status: previous,
          to_status: destination,
          revision: revision,
          disposition: chosen_disposition,
          severity: severity_for(action),
          reason: reason,
          internal_reason: reason,
          snapshot: record.moderation_snapshot
        )
        if record.is_a?(ShoutOut) && action == "approve"
          Ahoy::Event.track "shout_out_published", user: record.created_by, **record.funding_event_properties
        end
        resolved_reports = []
        if record.is_a?(ShoutOut) && action == "hide"
          resolved_reports = record.shout_out_reports.open.to_a
          if resolved_reports.any?
            now = Time.current
            record.shout_out_reports.open.update_all(resolution: "hidden", decision_reason: reason, resolved_by_id: actor.id,
              resolved_at: now, updated_at: now)
            resolved_reports.each { |report| report.resolution = "hidden" }
          end
        end
        emit_mixing_board_signals!(decision: decision, subject: record, open_reports: resolved_reports)
      end
      record
    rescue ShoutOuts::ReviewConflict => error
      raise Conflict, error.message
    end

    def self.disposition_for(action)
      case action
      when "approve" then "clean_approve"
      when "reject" then "reject_policy"
      when "hide" then "hide_policy"
      when "reopen" then "reopen_for_review"
      else "clean_approve"
      end
    end

    def self.severity_for(action)
      %w[reject hide].include?(action) ? "medium" : "none"
    end

    def self.emit_mixing_board_signals!(decision:, subject:, open_reports: [])
      category = MixingBoard.configuration.subject_for(subject.class)&.category || "other"
      now = decision.created_at || Time.current
      owner = subject.created_by
      author_signal = if decision.disposition == "approve_after_edit"
        "author_approved_after_edit"
      else
        {
          "approved" => "author_approved_clean",
          "rejected" => "author_rejected_policy",
          "hidden" => "author_hidden_policy"
        }[decision.to_status]
      end

      if owner && author_signal
        MixingBoard::Signal.create!(
          actor: owner,
          actor_kind: "human",
          role: "author",
          signal_kind: author_signal,
          severity: decision.severity,
          subject: subject,
          subject_category: category,
          decision_id: decision.id,
          idempotency_key: "#{decision.id}:author:Ace:#{owner.id}",
          occurred_at: now,
          created_at: now
        )
      end

      if decision.actor
        MixingBoard::Signal.create!(
          actor: decision.actor,
          actor_kind: "human",
          role: "reviewer",
          signal_kind: "reviewer_decision_recorded",
          severity: decision.severity,
          subject: subject,
          subject_category: category,
          decision_id: decision.id,
          idempotency_key: "#{decision.id}:reviewer:Ace:#{decision.actor.id}",
          occurred_at: now,
          created_at: now
        )
      end

      open_reports.each do |report|
        next unless report.reporter

        signal_kind = report.resolution == "hidden" ? "reporter_upheld" : "reporter_good_faith_kept"
        MixingBoard::Signal.create!(
          actor: report.reporter,
          actor_kind: "human",
          role: "reporter",
          signal_kind: signal_kind,
          severity: decision.severity,
          subject: subject,
          subject_category: category,
          decision_id: decision.id,
          idempotency_key: "#{decision.id}:reporter:#{report.id}",
          occurred_at: now,
          created_at: now
        )
      end
    end

    private_class_method :disposition_for, :severity_for, :emit_mixing_board_signals!
  end
end
