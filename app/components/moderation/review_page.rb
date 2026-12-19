# frozen_string_literal: true

class Moderation::ReviewPage < ApplicationComponent
  register_value_helper :l
  register_output_helper :ace_identity

  def view_template
    div(class: "moderation-page") { yield }
  end

  private

  def case_fields(fields)
    dl(class: "moderation-fields") do
      fields.each do |key, value|
        dt { key }
        dd { value }
      end
    end
  end

  def byline(actor, fallback, date)
    actor ? ace_identity(actor) : plain(fallback)
    plain " · #{l date, format: :long}"
  end

  def transition(decision)
    "#{decision.from_status || 'new'} → #{decision.to_status}"
  end

  def superseded(decision, audit: false)
    p(class: "round-caption") do
      plain "Overturns #{decision.action} decision (#{transition decision}"
      plain " · audit record" if audit
      plain ") by "
      byline decision.actor, "System or deleted account", decision.created_at
    end
  end
end
