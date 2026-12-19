output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @conference.name
  concat(browse_header @conference.name do
    concat link_to "Practice", new_game_round_path(conference_id: @conference.id), class: "game-button"
    concat engagements_action_bar_for @conference, variant: :bar
    concat link_to "Back to Conferences", conferences_path, class: "tool-button"
  end)
  concat browse_metadata "League" => entity_link(@conference.league), "Abbreviation" => @conference.abbreviation
  concat render_collection @divisions, parent: @conference, link_to_collection: true
  concat render_collection @teams, parent: @conference, link_to_collection: true
end
