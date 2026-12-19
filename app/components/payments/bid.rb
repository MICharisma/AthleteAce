# frozen_string_literal: true

class Payments::Bid < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith

  def initialize(draft:, available_cents:)
    @draft = draft
    @available_cents = available_cents
  end

  def view_template
    section(class: "payment-panel bid-panel", aria: { labelledby: "submit-shout-out-title" }) do
      bid_details
      form_with url: shout_outs_path, class: "payment-fields" do |form|
        form.hidden_field :draft_id, value: @draft.id
        form.hidden_field :draft_revision, value: @draft.lock_version
        render Payments::AmountField.new(form, "Your bid (USD)", name: :bid, placeholder: "0.00") do
          render partial("shared/shout_out_reach_estimate", post: nil)
        end
        payment_methods form
        form.submit "Continue with bid", class: "game-button payment-submit"
      end
    end
  end

  private

  def bid_details
    div(class: "bid-details") do
      h2(id: "submit-shout-out-title", class: "payment-heading") { "Submit your shout-out" }
      p { "Higher bids improve your chances of appearing near the top of the Feed, especially when your post goes live. Placement is never guaranteed." }
      p(class: "payment-note") { "Credit bids start at $0.01. Your bid is reserved during review and returned to your wallet if the post is rejected or taken down." }
      link_to "View credit wallet", wallet_path, class: "tool-button"
      p(class: "payment-note") { link_to(t("public_pages.payment_terms.link"), payment_terms_path, class: "tool-link") }
    end
  end

  def payment_methods(form)
    fieldset(class: "payment-methods") do
      legend { "Payment method" }
      payment_option form, "credit", "Use credit", "bid-credit-balance",
        t("shout_out_drafts.submission.wallet_balance", amount: usd(@available_cents)), checked: true
      payment_option form, "stripe", "Pay directly with Stripe", "bid-stripe-limits",
        t("shout_out_drafts.submission.stripe_limits")
    end
  end

  def payment_option(form, method, title, note_id, note, **options)
    label(class: "payment-method") do
      title_id = "bid-#{method}-label"
      form.radio_button :payment_method, method, aria: { labelledby: title_id, describedby: note_id }, **options
      span do
        strong(id: title_id) { title }
        whitespace
        span(id: note_id, class: "payment-note") { note }
      end
    end
  end
end
