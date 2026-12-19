output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Sports"
  concat browse_header "Sports"
  html.div(id: "sports") do
    @sports.each do |sport|
      html.div(id: dom_id(sport), class: "index-record") do
        concat display_name_with_lazy_logo(sport, logo_attribute: :icon_url)
        concat link_to pluralize(sport.leagues.count, "league"), [sport, :leagues]
        concat link_to pluralize(sport.teams.count, "team"), [sport, :teams]
        concat link_to pluralize(sport.players.count, "player"), [sport, :players]
      end
    end
  end
  concat browse_empty @sports, "Sports"
end
