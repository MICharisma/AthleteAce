content_for :title, "My shout-outs"

output_buffer << Feed::Submissions.new(@counts).render_in(self) do |page|
  page.heading "My shout-outs" do
    page.link_to "Write a draft", new_shout_out_draft_path, class: "game-button"
    page.link_to "Credit wallet", wallet_path, class: "tool-button"
    page.link_to "Payment receipts", payment_receipts_path, class: "tool-button"
  end
  page.render ResultsFrame.new do
    page.totals @bid_totals, @boost_total
    page.filters @filters, @status
    page.submissions @shout_outs, @pagy
  end
end
