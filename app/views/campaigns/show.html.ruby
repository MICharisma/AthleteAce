output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "#{@campaign.name} - #{@campaign.season.name}"
  concat(browse_header "#{@campaign.name} - #{@campaign.season.name}" do
    concat link_to "Seasonal memberships", [@campaign, :activations], class: "tool-button"
  end)
  concat browse_metadata "Team" => entity_link(@campaign.team), "Season" => entity_link(@campaign.season), "League" => entity_link(@campaign.league), "Sport" => entity_link(@campaign.sport), "Conference" => entity_link(@campaign.conference), "Division" => entity_link(@campaign.division), "Stadium" => entity_link(@campaign.home_stadium), "City" => entity_link(@campaign.home_city)
  concat render_collection @campaign.contests.competitions, title: "Competitions"
  concat render_collection @campaign.activated_players, title: "Seasonal players", logo_attribute: :photo_url
end
