output_buffer << ResultsFrame.render_in(self) do |html|
  content_for :title, "Contracts"
  concat browse_header "Contracts"
  concat raw(@pagy.series_nav)
  concat(index_collection("contracts") do
    @contracts.each do |contract|
      concat(index_record(contract, "contract-record") do
        concat(record_info_section do
          concat contract_info_display(contract)
        end)
        concat(record_stats_section do
          concat contract_stats_display(contract)
        end)
      end)
    end
  end)
  concat browse_empty @contracts, "Contracts"
  concat raw(@pagy.series_nav)
end
