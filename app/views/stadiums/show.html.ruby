output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @stadium.name
  concat browse_header @stadium.name
  concat browse_metadata "City" => entity_link(@stadium.city), "State" => entity_link(@stadium.state), "Country" => entity_link(@stadium.country), "Capacity" => (@stadium.capacity && number_with_delimiter(@stadium.capacity)), "Address" => @stadium.address
  concat render_collection @stadium.teams, parent: @stadium, link_to_collection: true
  concat render_collection @stadium.players.by_name, parent: @stadium, link_to_collection: true, limit: 12, logo_attribute: :photo_url
end
