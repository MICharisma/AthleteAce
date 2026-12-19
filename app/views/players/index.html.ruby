content_for :title, "Players"

output_buffer << Players::Index.render_in(self) do |page|
  page.heading
  page.player_sort_links
  page.players @players, @pagy, @engagement_summary
end
