destination = if @receipt.shout_out
  "View your shout-out: #{shout_out_url(@receipt.shout_out)}"
else
  "Open your credit wallet: #{wallet_url}"
end

output_buffer.safe_concat(<<~TEXT)
  Thanks for your payment

  We received #{number_to_currency(@receipt.amount)} and added it to your AthleteAce credit wallet#{" and reserved it for review on your shout-out to #{@receipt.shout_out.target_name}" if @receipt.shout_out}.

  Receipt number: #{@receipt.receipt_number}
  Paid: #{number_to_currency(@receipt.amount)} #{@receipt.currency.upcase}
  Purchase: #{@receipt.snapshot["line_item_description"]}
  Stripe payment: #{@receipt.snapshot["stripe_payment_intent_id"]}

  Your receipt is attached as a PDF. View it any time: #{payment_receipt_url(@receipt)}
  #{destination}

  #{@receipt.snapshot["tax_statement"]}
  Questions? Write to #{@receipt.snapshot["billing_email"]}.
TEXT
