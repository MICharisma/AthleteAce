output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @sport.name
  concat(browse_header @sport.name do
    concat link_to "Teams", [@sport, :teams], class: "tool-button"
    concat link_to "Players", [@sport, :players], class: "tool-button"
  end)
  concat render_collection @sport.leagues.order(:name), parent: @sport, link_to_collection: true
  concat render_collection @sport.conferences, parent: @sport, link_to_collection: true
  concat render_collection @sport.divisions, parent: @sport, link_to_collection: true
  concat render_collection @sport.teams.by_name, parent: @sport, link_to_collection: true, limit: 12
  concat render_collection @sport.players.by_name, parent: @sport, link_to_collection: true, limit: 12, logo_attribute: :photo_url
end
