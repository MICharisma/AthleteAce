# frozen_string_literal: true

class ShoutOutMailer < ApplicationMailer
  def approved(shout_out)
    prepare(shout_out)
    return unless @recipient_email.present?

    mail to: @recipient_email, subject: "Your shout-out for #{@shout_out.target_name} is live"
  end

  def rejected(shout_out, reason: nil)
    prepare(shout_out, reason: reason)
    return unless @recipient_email.present?

    mail to: @recipient_email, subject: "Your shout-out for #{@shout_out.target_name} was declined"
  end

  def hidden(shout_out, reason: nil)
    prepare(shout_out, reason: reason)
    return unless @recipient_email.present?

    mail to: @recipient_email, subject: "Your shout-out for #{@shout_out.target_name} was removed from Feed"
  end

  private

  def prepare(shout_out, reason: nil)
    @shout_out = shout_out
    @recipient_email = shout_out.created_by&.email
    @reason = ActionController::Base.helpers.strip_tags(reason.to_s).squish.presence
    @bid = ActionController::Base.helpers.number_to_currency(shout_out.bid_cents.to_i / 100.to_d)
    @paid = shout_out.bid_cents.to_i.positive?
  end
end
