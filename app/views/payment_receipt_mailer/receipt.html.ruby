output_buffer << Phlex::HTML.render_in(self) do |html|
  html.h1 { "Thanks for your payment" }
  html.p do
    html.plain "We received "
    html.strong { number_to_currency(@receipt.amount) }
    html.plain " and added it to your AthleteAce credit wallet"
    concat " and reserved it for review on your shout-out to #{@receipt.shout_out.target_name}" if @receipt.shout_out
    html.plain "."
  end
  html.table do
    html.tr do
      html.th(align: "left") { "Receipt number" }
      html.td { @receipt.receipt_number }
    end
    html.tr do
      html.th(align: "left") { "Paid" }
      html.td { "#{number_to_currency(@receipt.amount)} #{@receipt.currency.upcase}" }
    end
    html.tr do
      html.th(align: "left") { "Purchase" }
      html.td { @receipt.snapshot["line_item_description"] }
    end
    html.tr do
      html.th(align: "left") { "Stripe payment" }
      html.td { @receipt.snapshot["stripe_payment_intent_id"] }
    end
  end
  html.p { safe_join([ "Your receipt is attached as a PDF. You can also ", link_to("view it online", payment_receipt_url(@receipt)), " any time." ]) }
  html.p { @receipt.shout_out ? link_to("View your shout-out", shout_out_url(@receipt.shout_out)) : link_to("Open your credit wallet", wallet_url) }
  html.p { @receipt.snapshot["tax_statement"] }
  html.p { "Questions? Write to #{@receipt.snapshot['billing_email']}." }
end
