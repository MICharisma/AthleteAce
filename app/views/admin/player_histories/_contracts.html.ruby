output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p(class: "round-caption") { "Organization contracts do not establish a team assignment or game availability. The optional legacy team is shown as recorded." }
  html.div(class: "data-table") do
    html.table do
      html.thead do
        html.tr do
          html.th { "Organization" }
          html.th { "Start" }
          html.th { "End" }
          html.th { "Legacy team" }
          html.th { "Recorded details" }
        end
      end
      html.tbody do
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
  end
end
