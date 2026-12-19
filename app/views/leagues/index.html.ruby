output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Leagues"
  concat browse_header "Leagues"
  html.div(class: "mb-4 text-center") { link_to "Play: Guess the Division", new_game_round_path(game_type: "guess_the_division"), class: "game-button" }
  concat league_sort_links
  html.div(id: "leagues") do
    @leagues.each do |league|
      html.div(id: dom_id(league), class: "index-record") do
        concat display_name_with_lazy_logo league
        concat association_links league
        concat display_name_with_lazy_logo league.jurisdiction
        concat display_name_with_lazy_logo league.sport, logo_attribute: :icon_url
        if league.teams.any?
          concat quiz_link(league, title: "Test your knowledge of teams in #{league.name}")
        end
      end
    end
  end
  concat browse_empty @leagues, "Leagues"
end
