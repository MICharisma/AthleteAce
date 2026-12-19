output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Payment status"
  status = @purchase.status
  html.div(class: "payment-page") do
    concat(browse_header "Payment status", eyebrow: "Feed" do
      concat link_to "Credit wallet", wallet_path, class: "tool-button" if status == "pending" || @purchase.shout_out
    end)
    html.section(class: "payment-panel payment-receipt", data: { status: status }, aria: { labelledby: "payment-status-title" }) do
      html.div(class: "payment-receipt-summary") do
        html.span(class: "payment-status-icon") { icon({ "paid" => "check", "pending" => "history", "expired" => "info-circle" }.fetch(status), size: 26) }
        html.h2(id: "payment-status-title", class: "payment-heading") { t(".#{status}") }
        html.p(class: "payment-amount") { number_to_currency(@purchase.amount_cents / 100.to_d) }
      end
      html.div(class: "payment-receipt-details") do
        case status
        when "paid"
          html.p { "The full amount has been credited#{' and reserved for your shout-out' if @purchase.shout_out}." }
          if (receipt = @purchase.payment_receipt)
            html.p(class: "payment-note") do
              html.plain "Receipt "
              html.strong { receipt.receipt_number }
            end
            html.div(class: "payment-actions") do
              concat link_to "View receipt", payment_receipt_path(receipt), class: "tool-button"
              concat link_to "Download PDF", payment_receipt_path(receipt, format: :pdf), class: "tool-button"
            end
          end
        when "pending"
          html.p { "Credit appears after Stripe confirms payment. Returning here does not confirm a charge." }
        when "expired"
          html.p { t(@purchase.shout_out ? ".expired_shout_out" : ".expired_wallet") }
        end
        html.div(class: "payment-actions") do
          if status == "pending"
            concat button_to "Resume Stripe checkout", pay_stripe_purchase_path(@purchase), class: "game-button",
              disabled: !StripeCheckout.configured?, data: { turbo: false }
            concat link_to "Refresh status", stripe_purchase_path(@purchase), class: "tool-button"
            concat link_to "Your shout-out", shout_out_path(@purchase.shout_out), class: "tool-link" if @purchase.shout_out
          elsif @purchase.shout_out
            concat link_to "Your shout-out", shout_out_path(@purchase.shout_out), class: "game-button"
          else
            concat link_to "Credit wallet", wallet_path, class: "game-button"
          end
        end
      end
    end
  end
end
