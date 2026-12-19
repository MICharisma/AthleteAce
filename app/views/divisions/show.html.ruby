output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @division.name
  concat(browse_header @division.name do
    concat link_to "Practice", new_game_round_path(division_id: @division.id), class: "game-button"
    concat engagements_action_bar_for @division, variant: :bar
    concat link_to "Back to Divisions", divisions_path, class: "tool-button"
  end)
  concat browse_metadata "Conference" => entity_link(@division.conference), "League" => entity_link(@division.league), "Abbreviation" => @division.abbreviation
  concat render_collection @teams, parent: @division, link_to_collection: true
end
