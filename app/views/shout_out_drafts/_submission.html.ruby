output_buffer << Phlex::HTML.render_in(self) do |html|
  html.section(class: "payment-panel bid-panel", aria: { labelledby: "submit-shout-out-title" }) do
    html.div(class: "bid-details") do
      html.h2(id: "submit-shout-out-title", class: "payment-heading") { "Submit your shout-out" }
      html.p { "Higher bids improve your chances of appearing near the top of the Feed, especially when your post goes live. Placement is never guaranteed." }
      html.p(class: "payment-note") { "Credit bids start at $0.01. Your bid is reserved during review and returned to your wallet if the post is rejected or taken down." }
      concat link_to "View credit wallet", wallet_path, class: "tool-button"
      html.p(class: "payment-note") { link_to("Payment & refund terms", payment_terms_path, class: "tool-link") }
    end
    concat(form_with url: shout_outs_path, class: "payment-fields" do |form|
      concat form.hidden_field :draft_id, value: @draft.id
      concat form.hidden_field :draft_revision, value: @draft.lock_version
      html.div(class: "payment-field", data: { controller: "payment-amount" }) do
        concat form.label :bid, "Your bid (USD)"
        concat form.number_field :bid, min: "0.01", step: "0.01", required: true, placeholder: "0.00", class: "account-input payment-amount-input",
          data: { payment_amount_target: "amount", action: "input->payment-amount#syncSuggestions" }
        concat render "shared/shout_out_reach_estimate", post: nil
      end
      html.fieldset(class: "payment-methods") do
        html.legend { "Payment method" }
        html.label(class: "payment-method") do
          concat form.radio_button :payment_method, "credit", checked: true, aria: { labelledby: "bid-credit-label", describedby: "bid-credit-balance" }
          html.span do
            html.strong(id: "bid-credit-label") { "Use credit" }
            html.whitespace
            html.span(id: "bid-credit-balance", class: "payment-note") { t(".wallet_balance", amount: number_to_currency(current_ace.credit_account&.available_cents.to_i / 100.to_d)) }
          end
        end
        html.label(class: "payment-method") do
          concat form.radio_button :payment_method, "stripe", aria: { labelledby: "bid-stripe-label", describedby: "bid-stripe-limits" }
          html.span do
            html.strong(id: "bid-stripe-label") { "Pay directly with Stripe" }
            html.whitespace
            html.span(id: "bid-stripe-limits", class: "payment-note") { t(".stripe_limits") }
          end
        end
      end
      concat form.submit "Continue with bid", class: "game-button payment-submit"
    end)
  end
end
