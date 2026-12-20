output_buffer << Phlex::HTML.render_in(self) do |html|
  html.render Browse::StudyHeader.new(@division, practice: new_game_round_path(division_id: @division.id)) do
    link_to "Back to Divisions", divisions_path, class: "tool-button"
  end
  concat browse_metadata "Conference" => entity_link(@division.conference), "League" => entity_link(@division.league), "Abbreviation" => @division.abbreviation
  concat render_collection @teams, parent: @division, link_to_collection: true
end
