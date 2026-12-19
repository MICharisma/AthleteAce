output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p(class: "round-caption") { "Effective dates have day resolution. These records do not supply an exact event time or automatically change contracts and stints." }
  html.div(class: "data-table") do
    html.table do
      html.thead do
        html.tr do
          html.th { "Event" }
          html.th { "Effective date" }
          html.th { "From organization" }
          html.th { "To organization" }
          html.th { "From team" }
          html.th { "To team" }
          html.th { "Recorded metadata" }
        end
      end
      html.tbody do
        @records.each do |entry|
          event = entry.event
          html.tr do
            html.td do
              concat event.kind
              html.p(class: "round-caption") do
                concat event.entity_code.presence || "No event code"
                html.plain " · "
                concat entry.entity_code.presence || "No entry code"
              end
            end
            html.td { event.effective_on&.iso8601 || "Unknown" }
            html.td { entry.from_organization&.name || "Not set" }
            html.td { entry.to_organization&.name || "Not set" }
            html.td { entry.from_team&.name || "Not set" }
            html.td { entry.to_team&.name || "Not set" }
            html.td do
              concat render "metadata", source: event.source, details: event.details
              html.details do
                html.summary { "Player entry details" }
                html.p { entry.details.to_json }
              end
            end
          end
        end
      end
    end
  end
end
