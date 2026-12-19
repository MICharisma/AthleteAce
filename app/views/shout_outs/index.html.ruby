output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "My shout-outs"
  concat(browse_header "My shout-outs", eyebrow: "Feed" do
    concat link_to "Write a draft", new_shout_out_draft_path, class: "game-button"
    concat link_to "Credit wallet", wallet_path, class: "tool-button"
    concat link_to "Payment receipts", payment_receipts_path, class: "tool-button"
  end)
  html.section(class: "round-panel", "aria-labelledby": "bid-totals-title") do
    html.h2(id: "bid-totals-title", class: "profile-section-title") { "Your bid totals" }
    html.p(class: "round-caption") { "Across all your submissions. Your available credit is in the wallet." }
    html.dl(class: "shout-out-bid-totals") do
      { "unfunded" => "Awaiting payment", "reserved" => "Reserved for review", "spent" => "Spent on live posts", "refunded" => "Returned as credit" }.each do |status, label|
        html.div do
          html.dt { label }
          html.dd("data-bid-total": status.to_s) { number_to_currency(@bid_totals.fetch(status, 0) / 100.to_d) }
        end
      end
      html.div do
        html.dt { "Spent on boosts" }
        html.dd("data-bid-total": "boosts") { number_to_currency(@boost_total / 100.to_d) }
      end
    end
  end
  html.nav(class: "page-actions shout-out-history-filters", "aria-label": "Filter your shout-outs") do
    @filters.each do |status, filter|
      concat link_to "#{filter.fetch(:label)} (#{@counts.fetch(status)})", shout_outs_path(status: status), class: "tool-button", aria: { current: (@status == status ? "page" : nil) }
    end
  end
  if @shout_outs.any?
    @shout_outs.each do |post|
      html.article(class: "round-panel") do
        html.h2(class: "profile-section-title") { post.target_name }
        html.p(class: "draft-message") { post.message }
        html.p { shout_out_history_summary(post) }
        concat link_to "Details", shout_out_path(post), class: "tool-button"
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  else
    html.section(class: "round-panel") do
      if @counts.fetch("all").zero?
        html.h2 { "No shout-outs yet." }
        html.p { "Write a draft and choose your bid to submit one." }
      else
        html.h2 { "No shout-outs in this status." }
        concat link_to "Show all shout-outs", shout_outs_path, class: "tool-button"
      end
    end
  end
end
