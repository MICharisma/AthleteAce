output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p(class: "round-caption") { "Organization contracts do not establish a team assignment or game availability. The optional legacy team is shown as recorded." }
  html.render Admin::DataTable.new("Organization", "Start", "End", "Legacy team", "Recorded details") do
    @records.each do |contract|
      html.tr do
        html.td do
          concat contract.organization.name
          html.p(class: "round-caption") { contract.entity_code.presence || "No entity code" }
        end
        html.td { contract.start_date&.iso8601 || "Unknown" }
        html.td { contract.end_date&.iso8601 || "Unknown" }
        html.td { contract.team&.name || "Not set" }
        html.td { contract.details.to_json }
      end
    end
  end
end
