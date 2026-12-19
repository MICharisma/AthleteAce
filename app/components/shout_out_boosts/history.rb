# frozen_string_literal: true

class ShoutOutBoosts::History < ApplicationComponent
  register_value_helper :current_ace
  register_value_helper :l

  def initialize(boosts:, owner:)
    @boosts = boosts
    @owner = owner
  end

  def view_template
    return if @boosts.empty?

    render RoundPanel.new(t(@owner ? ".title_owner" : ".title_booster"), id: "shout-out-boosts-title") do
      ol(class: "shout-out-boost-history") do
        @boosts.each { |boost| entry boost }
      end
    end
  end

  private

  def entry(boost)
    li(data: { boost: boost.status }) do
      strong { usd boost.amount_cents }
      whitespace
      span(class: "shout-out-booster") { boost.booster_id == current_ace.id ? t(".you") : boost.booster.public_name } if @owner
      time(datetime: boost.created_at.iso8601) { l(boost.created_at, format: :long) }
      case boost.status
      when "refunded"
        span { t(".refunded") }
      when "cancelled"
        span { t(".cancelled", amount: usd(boost.returned_cents), count: boost.views_since) }
      else
        span { t(".views_since", count: boost.views_since) }
        cancellation boost if @owner
      end
    end
  end

  def cancellation(boost)
    returned = usd boost.remaining_cents
    confirm = t(boost.remaining_cents < boost.amount_cents ? ".confirm_partly_used" : ".confirm_unused",
      boost: usd(boost.amount_cents), amount: returned, name: boost.booster.public_name)
    button_to t(".cancel", amount: returned), shout_out_shout_out_boost_path(boost.shout_out, boost), method: :delete,
      class: "tool-button", form: { data: { turbo_confirm: confirm } }
  end
end
