output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Payment receipts"
  html.div(class: "payment-page") do
    concat(browse_header "Payment receipts", eyebrow: "Feed" do
      concat link_to "Credit wallet", wallet_path, class: "tool-button"
      concat link_to "My shout-outs", shout_outs_path, class: "tool-button"
    end)
    html.section(class: "payment-panel", aria: { labelledby: "payment-receipts-title" }) do
      html.h2(id: "payment-receipts-title", class: "payment-heading") { "Your receipts" }
      if @receipts.any?
        html.ul(class: "wallet-history") do
          @receipts.each do |receipt|
            html.li(id: dom_id(receipt, :listing_for)) do
              html.div do
                html.strong { link_to(receipt.receipt_number, payment_receipt_path(receipt)) }
                html.p(class: "payment-note") { receipt.snapshot["line_item_description"] }
                html.time(datetime: receipt.issued_at.iso8601, class: "payment-note") { l(receipt.issued_at.to_date, format: :long) }
              end
              html.dl(class: "wallet-changes") do
                html.div do
                  html.dt { "Paid" }
                  html.dd { number_to_currency(receipt.amount) }
                end
                html.div do
                  html.dt { "Receipt" }
                  html.dd { link_to("Download PDF", payment_receipt_path(receipt, format: :pdf)) }
                end
              end
            end
          end
        end
        concat raw(@pagy.series_nav) if @pagy.pages > 1
      else
        html.p(class: "wallet-empty payment-note") { "No receipts yet. A receipt appears here after Stripe confirms each payment." }
      end
    end
  end
end
