output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Campaigns"
  concat browse_header "Campaigns"
  html.div(id: "campaigns") do
    @campaigns.each do |campaign|
      concat(index_record campaign do
        concat link_to campaign.name, campaign, class: "identity-name"
        concat entity_link campaign.team
        concat entity_link campaign.season
        concat entity_link campaign.league
      end)
    end
  end
  concat browse_empty @campaigns, "Campaigns"
end
