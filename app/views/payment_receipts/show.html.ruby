content_for :title, "Receipt #{@receipt.receipt_number}"

output_buffer << Payments::Confirmation.new.render_in(self) do |page|
  page.heading "Payment receipt" do
    page.link_to "All receipts", payment_receipts_path, class: "tool-button"
    page.download @receipt, class: "game-button"
  end
  page.receipt @receipt do
    page.totals @receipt
    page.billing @receipt.snapshot
    page.return_links @receipt.shout_out do
      page.link_to "My shout-outs", shout_outs_path, class: "tool-button"
    end
  end
end
