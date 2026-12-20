content_for :title, "Most shouted"

output_buffer << Feed::Leaderboard.new(@leaderboard, sport: @sport, league: @league).render_in(self) do |page|
  page.heading("Most shouted") { page.back_to_feed }
  page.render ResultsFrame.new do
    page.week
    page.filters @sports, @leagues
    page.week_navigation
    page.standings @rows, @targets, @pagy
    page.top_post @top_post if @top_post
  end
end
