output_buffer << Phlex::HTML.render_in(self) do |html|
  html.render Browse::StudyHeader.new(@conference, practice: new_game_round_path(conference_id: @conference.id)) do
    link_to "Back to Conferences", conferences_path, class: "tool-button"
  end
  concat browse_metadata "League" => entity_link(@conference.league), "Abbreviation" => @conference.abbreviation
  concat render_collection @divisions, parent: @conference, link_to_collection: true
  concat render_collection @teams, parent: @conference, link_to_collection: true
end
