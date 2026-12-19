output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Conferences"
  concat browse_header "Conferences"
  html.div(class: "mb-4 text-center") { link_to "Play: Guess the Division", new_game_round_path(game_type: "guess_the_division"), class: "game-button" }
  html.div(id: "conferences") do
    @conferences.each do |conference|
      html.div(id: dom_id(conference), class: "index-record") do
        concat display_name_with_lazy_logo conference
        concat display_name_with_lazy_logo conference.league
        concat association_links conference
        if conference.teams.any?
          concat quiz_link(conference, title: "Test your knowledge of teams in #{conference.name}")
        end
      end
    end
  end
  concat browse_empty @conferences, "Conferences"
end
