output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Receipt #{@receipt.receipt_number}"
  snapshot = @receipt.snapshot
  html.div(class: "payment-page") do
    concat(browse_header "Payment receipt", eyebrow: "Feed" do
      concat link_to "All receipts", payment_receipts_path, class: "tool-button"
      concat link_to "Download PDF", payment_receipt_path(@receipt, format: :pdf), class: "game-button"
    end)
    html.section(class: "payment-panel payment-receipt", data: { status: "paid" }, aria: { labelledby: "payment-receipt-title" }) do
      html.div(class: "payment-receipt-summary") do
        html.span(class: "payment-status-icon") { icon("check", size: 26) }
        html.h2(id: "payment-receipt-title", class: "payment-heading") { @receipt.receipt_number }
        html.p(class: "payment-amount") { number_to_currency(@receipt.amount) }
        html.p(class: "payment-note") { "Paid #{@receipt.issued_at.utc.strftime('%B %-d, %Y at %H:%M UTC')}" }
      end
      html.div(class: "payment-receipt-details") do
        html.p { snapshot["line_item_description"] }
        html.dl(class: "shout-out-bid-totals") do
          html.div do
            html.dt { "Subtotal" }
            html.dd { number_to_currency(@receipt.amount) }
          end
          html.div do
            html.dt { "Tax" }
            html.dd { number_to_currency(0) }
          end
          html.div do
            html.dt { "Total paid (#{@receipt.currency.upcase})" }
            html.dd { number_to_currency(@receipt.amount) }
          end
        end
        html.dl(class: "shout-out-bid-totals") do
          html.div do
            html.dt { "Billed to" }
            html.dd { snapshot["buyer_username"] }
          end
          html.div do
            html.dt { "Email" }
            html.dd { snapshot["buyer_email"] }
          end
          html.div do
            html.dt { "Stripe payment" }
            html.dd { snapshot["stripe_payment_intent_id"] }
          end
        end
        html.p(class: "payment-note") { snapshot["tax_statement"] }
        html.p(class: "payment-note") do
          concat snapshot["legal_entity_name"]
          html.plain " · "
          concat snapshot["business_address"]
          html.plain " · "
          concat mail_to snapshot["billing_email"]
        end
        html.p(class: "payment-note") do
          html.plain "Purchased under the "
          concat link_to "payment terms", payment_terms_path
          html.plain ", version "
          concat snapshot["terms_version"]
          html.plain "."
        end
        html.div(class: "payment-actions") do
          if @receipt.shout_out
            concat link_to "Your shout-out", shout_out_path(@receipt.shout_out), class: "game-button"
          else
            concat link_to "Credit wallet", wallet_path, class: "game-button"
          end
          concat link_to "My shout-outs", shout_outs_path, class: "tool-button"
        end
      end
    end
  end
end
