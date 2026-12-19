content_for :title, "Payment status"

output_buffer << Payments::Confirmation.new.render_in(self) do |page|
  page.heading "Payment status" do
    page.link_to "Credit wallet", wallet_path, class: "tool-button" if @purchase.status == "pending" || @purchase.shout_out
  end
  page.checkout @purchase do
    case @purchase.status
    when "paid"
      page.credited @purchase
    when "pending"
      page.p { "Credit appears after Stripe confirms payment. Returning here does not confirm a charge." }
      page.resume_checkout @purchase
    when "expired"
      page.p { t(@purchase.shout_out ? ".expired_shout_out" : ".expired_wallet") }
    end
    page.return_links @purchase.shout_out unless @purchase.status == "pending"
  end
end
