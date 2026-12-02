module Moderation
  class ResolveReports
    def self.call(post:, actor:, action:, revision:, last_report_id:, reason:)
      raise Review::Forbidden, "Review requires a moderator or admin." unless actor.can_moderate?
      raise Review::Forbidden, "Another reviewer must decide your submission." if post.created_by_id == actor.id
      raise ArgumentError, "Choose Keep live or Hide." unless %w[keep hide].include?(action)
      raise ArgumentError, "Give a reason of at most 2000 characters." if reason.blank? || reason.length > 2000
      post.with_lock(requires_new: true) do
        if ModerationEscalation.open.exists?(subject: post)
          raise Review::Forbidden, "An admin must resolve the escalation before deciding reports."
        end
        reports = post.shout_out_reports.open
        raise Review::Forbidden, "Another reviewer must decide your report." if reports.where(reporter_id: actor.id).exists?
        latest_report_id = reports.order(created_at: :desc, id: :desc).pick(:id)
        unless post.approved? && post.funding_status == "spent" && post.moderation_revision == revision &&
            latest_report_id.present? && latest_report_id == last_report_id.to_s
          raise Review::Conflict, "The post or its reports changed. Reload before deciding."
        end
        if action == "hide"
          Review.call(record: post, actor: actor, action: "hide", revision: revision, status: "approved", reason: reason)
        else
          open_reports = reports.to_a
          now = Time.current
          reports.update_all(resolution: "kept_live", decision_reason: reason, resolved_by_id: actor.id,
            resolved_at: now, updated_at: now)
          decision = post.moderation_decisions.create!(
            actor: actor,
            actor_type: "Ace",
            actor_kind: "human",
            decision_mode: "human",
            action: "keep",
            from_status: "approved",
            to_status: "approved",
            revision: revision,
            disposition: "keep_report_good_faith",
            severity: "none",
            reason: reason,
            internal_reason: reason,
            snapshot: post.moderation_snapshot
          )
          open_reports.each do |report|
            next unless report.reporter

            MixingBoard::Signal.create!(
              actor: report.reporter,
              actor_kind: "human",
              role: "reporter",
              signal_kind: "reporter_good_faith_kept",
              severity: "none",
              subject: post,
              subject_category: "short_post",
              decision_id: decision.id,
              idempotency_key: "#{decision.id}:reporter:#{report.id}",
              occurred_at: now,
              created_at: now
            )
          end
          MixingBoard::Signal.create!(
            actor: actor,
            actor_kind: "human",
            role: "reviewer",
            signal_kind: "reviewer_decision_recorded",
            severity: "none",
            subject: post,
            subject_category: "short_post",
            decision_id: decision.id,
            idempotency_key: "#{decision.id}:reviewer:Ace:#{actor.id}",
            occurred_at: now,
            created_at: now
          )
        end
      end
    end
  end
end
