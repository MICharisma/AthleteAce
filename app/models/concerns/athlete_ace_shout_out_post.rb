# frozen_string_literal: true

module AthleteAceShoutOutPost
  extend ActiveSupport::Concern

  include Moderatable

  module ReviewSettlement
    def settle_review!(action, decision: nil)
      super(action)

      if action == "approve"
        Ahoy::Event.track "shout_out_published", user: created_by, **funding_event_properties
      elsif action == "hide"
        open_reports = shout_out_reports.open
        if open_reports.exists?
          now = Time.current
          open_reports.update_all(
            resolution: "hidden",
            decision_reason: decision&.internal_reason,
            resolved_by_id: decision&.actor_id,
            resolved_at: now,
            updated_at: now
          )
        end
      end

      notify_author_of_review(action, decision)
    end

    private

    def notify_author_of_review(action, decision)
      return unless %w[approve reject hide].include?(action) && created_by&.email.present?

      reason = decision&.author_feedback.presence || decision&.internal_reason.presence
      ActiveRecord.after_all_transactions_commit do
        case action
        when "approve" then ShoutOutMailer.approved(self).deliver_later
        when "reject" then ShoutOutMailer.rejected(self, reason: reason).deliver_later
        when "hide" then ShoutOutMailer.hidden(self, reason: reason).deliver_later
        end
      end
    end
  end

  included do
    prepend ReviewSettlement
    normalizes :message, with: PlainText::NORMALIZER
    validates :payment_method, inclusion: { in: %w[credit stripe] }
    has_many :stripe_purchases, dependent: :restrict_with_error
    after_reserve_credit :record_moderation_submission!

    scope :matching_text, ->(query) {
      joins(:created_by).where("shout_outs.target_name ILIKE :term OR shout_outs.message ILIKE :term OR CONCAT_WS(' ', '@' || aces.username, aces.display_name) ILIKE :term",
        term: "%#{sanitize_sql_like(query)}%")
    }
  end

  def moderation_snapshot
    super.merge(
      "funding_status" => funding_status,
      "target_type" => target_links.first&.target_type,
      "target_id" => target_links.first&.target_id,
      "targets" => target_links.map { |link| link.slice(:target_type, :target_id, :name) }
    )
  end

  def validate_moderation_review!(action, actor: nil)
    if action == "hide" && actor && shout_out_reports.open.where(reporter_id: actor.id).exists?
      raise MixingBoard::Unauthorized, "Another reviewer must decide your report."
    end
  end

  def open_report_by?(actor)
    actor.present? && shout_out_reports.open.where(reporter_id: actor.id).exists?
  end

  def escalation_snapshot_current?(snapshot)
    funding_status == snapshot["funding_status"]
  end

  def admin_display
    formatted_targets = target_links.map { |link| "#{link.target_type}: #{link.name}" }.join(", ").presence || target_name
    formatted_bid = if bid_cents.to_i.positive?
      "$#{format('%.2f', bid_cents / 100.0)} (#{[ payment_method, funding_status ].compact.join(' · ')})"
    else
      "Free"
    end
    style = [ blast, boom ].reject { |value| value.blank? || %w[plain still].include?(value) }.join(" / ").presence

    {
      type_label: "Shout-Out",
      title: "Shout-Out to #{target_name}",
      subtitle: nil,
      fields: {
        "Message" => message,
        "Targets" => formatted_targets,
        "Bid" => formatted_bid,
        "Style" => style
      }.compact_blank
    }
  end

  def record_submission_on_create?
    funding_status != "unfunded"
  end
end
