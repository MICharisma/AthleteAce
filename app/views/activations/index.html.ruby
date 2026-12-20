output_buffer << ResultsFrame.render_in(self) do |html|
  content_for :title, "Activations"
  if @campaign
    concat browse_header "#{@campaign.name} · #{@campaign.season.label.presence || @campaign.season.year.number}"
    html.p { pluralize(@campaign.activations.count, "known seasonal player") }
  else
    concat browse_header "Seasonal memberships"
  end
  concat raw(@pagy.series_nav)
  concat browse_empty @activations, "Seasonal memberships"
  concat(index_collection("activations") do
    @activations.each do |activation|
      concat(index_record(activation, "activation-record") do
        concat(record_info_section do
          concat activation_info_display(activation)
        end)
        concat(record_stats_section do
          concat activation_stats_display(activation)
        end)
      end)
    end
  end)
  concat raw(@pagy.series_nav)
end
