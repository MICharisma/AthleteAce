content_for :title, "Payment receipts"

output_buffer << Payments::Receipts.new.render_in(self) do |page|
  page.heading "Payment receipts" do
    page.link_to "Credit wallet", wallet_path, class: "tool-button"
    page.link_to "My shout-outs", shout_outs_path, class: "tool-button"
  end
  page.render(ResultsFrame.new) { page.listing @receipts, @pagy }
end
