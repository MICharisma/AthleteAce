output_buffer << Phlex::HTML.render_in(self) do |html|
  html.render Browse::StudyHeader.new(@city, practice: new_game_round_path(city_id: @city.id))
  concat browse_metadata "State" => entity_link(@city.state), "Country" => entity_link(@city.country)
  concat render_collection @city.stadiums.order(stadiums: { name: :asc }), parent: @city, link_to_collection: true
  if @city.stadiums.any?
    html.section(class: "related-section") do
      html.h2(class: "profile-section-title") { "Venue details" }
      concat browse_metadata @city.stadiums.to_h { |stadium| [stadium.name, safe_join([stadium.address, ("#{number_with_delimiter(stadium.capacity)} capacity" if stadium.capacity)].compact_blank, " · ")] }
    end
  end
  concat render_collection @city.teams.distinct.by_name, parent: @city, link_to_collection: true
  concat render_collection @city.players.by_name, parent: @city, link_to_collection: true, title: "Players born here", limit: 12, logo_attribute: :photo_url
end
