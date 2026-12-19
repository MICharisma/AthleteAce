output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @state.name
  concat browse_header @state.name
  concat browse_metadata "Country" => entity_link(@state.country)
  concat render_collection @state.cities.order(:name), parent: @state, link_to_collection: true, limit: 12
  concat render_collection @state.stadiums.order(stadiums: { name: :asc }), parent: @state, link_to_collection: true
  concat render_collection @state.teams.distinct.by_name, parent: @state, link_to_collection: true
  concat render_collection @state.players.by_name, parent: @state, link_to_collection: true, title: "Players born here", limit: 12, logo_attribute: :photo_url
end
