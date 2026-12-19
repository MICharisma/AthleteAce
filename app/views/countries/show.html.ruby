output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @country.name
  concat browse_header @country.name
  concat render_collection @country.states.order(:name), parent: @country, link_to_collection: true, logo_attribute: :flag_url
  concat render_collection @country.cities.order(cities: { name: :asc }), parent: @country, link_to_collection: true, limit: 12
  concat render_collection @country.stadiums.order(stadiums: { name: :asc }), parent: @country, link_to_collection: true, limit: 12
  concat render_collection @country.leagues, parent: @country, link_to_collection: true
end
