# frozen_string_literal: true

module Moderation
  class Overturn
    OVERTURNABLE_ACTIONS = %w[approve reject hide].freeze

    def self.target_decision_for(subject, revision: subject.moderation_revision)
      candidate = subject.moderation_decisions
        .where(revision: revision, action: OVERTURNABLE_ACTIONS)
        .order(created_at: :desc, id: :desc)
        .first
      return nil if candidate.nil? || candidate.overturned?

      candidate
    end

    def self.outcome_options_for(subject, target_decision)
      return {} unless target_decision && subject.moderation_status != "pending"

      case subject.moderation_status
      when "approved"
        if subject.is_a?(ShoutOut)
          {
            "hide" => {
              label: "Overturn approval and hide (refund credit)",
              to_status: "hidden",
              preserve_status: false
            }
          }
        else
          {
            "hide" => { label: "Overturn approval and hide", to_status: "hidden", preserve_status: false },
            "reopen" => { label: "Overturn approval and reopen for review", to_status: "pending", preserve_status: false }
          }
        end
      when "rejected", "hidden"
        if subject.is_a?(ShoutOut) && subject.funding_status == "refunded"
          {
            "record_only" => {
              label: "Record formal overturn (keep refunded; author copies to new draft)",
              to_status: subject.moderation_status,
              preserve_status: true
            }
          }
        else
          {
            "approve" => { label: "Overturn and approve", to_status: "approved", preserve_status: false },
            "reopen" => { label: "Overturn and reopen for review", to_status: "pending", preserve_status: false }
          }
        end
      else
        {}
      end
    end

    def self.blocker_reason_for(subject:, target_decision:, actor:)
      return "An admin must overturn moderation decisions." unless actor&.may?(:overturn)
      return "Another admin must overturn your submission." if subject.created_by_id == actor.id
      return "Another admin must overturn your own decision." if target_decision.actor_id == actor.id
      if MixingBoard::Report.open.where(subject: subject, reporter: actor).exists? ||
          (subject.respond_to?(:open_report_by?) && subject.open_report_by?(actor))
        return "Another admin must decide your report."
      end

      nil
    end

    def self.call(subject:, actor:, revision:, status:, target_decision_id:, outcome:, internal_reason:, escalation: nil)
      if subject.moderation_revision != revision || subject.moderation_status != status.to_s
        raise MixingBoard::Conflict, "This item changed. Reload before overturning."
      end

      target_decision = subject.moderation_decisions.find_by(id: target_decision_id)
      raise ArgumentError, "Choose a recorded decision to overturn." unless target_decision

      spec = outcome_options_for(subject, target_decision)[outcome.to_s]
      raise ArgumentError, "Choose a valid overturn outcome for this submission." unless spec

      MixingBoard::Overturn.call(
        subject: subject,
        actor: actor,
        revision: revision,
        status: status,
        target_decision: target_decision,
        to_status: spec[:to_status],
        internal_reason: internal_reason,
        window_days: nil,
        allow_human: true,
        preserve_status: spec[:preserve_status],
        escalation: escalation
      )
    end
  end
end
