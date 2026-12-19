# frozen_string_literal: true

class ShoutOutBoosts::Panel < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith
  register_value_helper :current_ace
  register_value_helper :suggested_boost_amounts

  def initialize(post:, available_cents:)
    @post = post
    @available_cents = available_cents
  end

  def view_template
    return unless @post.live?

    section(id: "boost", class: "round-panel", aria: { labelledby: "shout-out-boost-title" }) do
      h2(id: "shout-out-boost-title", class: "profile-section-title") { t(".title") }
      if current_ace.nil?
        p { t(".sign_in_explainer") }
        link_to t(".sign_in"), new_ace_session_path, class: "game-button"
      elsif current_ace.active_posting_mute
        p(class: "round-caption") { t(".muted") }
      else
        boost_form
      end
    end
  end

  private

  def boost_form
    own = @post.created_by_id == current_ace.id
    p { t(own ? ".explainer_own" : ".explainer_other") }
    p(class: "round-caption") { t(".available_credit", amount: usd(@available_cents)) }
    form_with url: shout_out_shout_out_boosts_path(@post), class: "payment-form" do |form|
      form.hidden_field :request_key, value: SecureRandom.uuid
      render Payments::AmountField.new(form, t(".amount"), suggestions: suggested_boost_amounts(@available_cents), compact: true) do
        render partial("shared/shout_out_reach_estimate", post: @post)
      end
      form.submit t(".submit"), class: "game-button"
    end
    link_to t(".add_credit"), wallet_path, class: "tool-link"
  end
end
