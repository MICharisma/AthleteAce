content_for :title, "Credit wallet"

output_buffer << Payments::Wallet.new.render_in(self) do |page|
  page.heading "Credit wallet" do
    page.link_to "My shout-outs", shout_outs_path, class: "tool-button"
    page.link_to "Payment receipts", payment_receipts_path, class: "tool-button"
  end
  page.div(class: "wallet-layout") do
    page.balance @account
    page.buy_credit @suggested_amounts_cents
    page.render(ResultsFrame.new) { page.history @entries, @pagy }
  end
end
