content_for :title, "Shout-out revenue"

output_buffer << Admin::Revenue.new(@revenue).render_in(self) do |page|
  page.heading
  page.date_range
  page.period_totals
  page.wallet_balances @available, @reserved, live_count: @live_count, paying_aces: @paying_aces
  page.daily_flows
  page.top_targets @targets
end
