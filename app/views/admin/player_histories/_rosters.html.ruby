output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p(class: "round-caption") { "Roster observations are not actual appearances. Coverage describes the observation, and an effective date can differ from the observation time." }
  html.div(class: "data-table") do
    html.table do
      html.thead do
        html.tr do
          html.th { "Campaign" }
          html.th { "Effective date" }
          html.th { "Observed at" }
          html.th { "Roster" }
          html.th { "Status" }
          html.th { "Jersey" }
          html.th { "Recorded metadata" }
        end
      end
      html.tbody do
        @records.each do |entry|
          roster = entry.roster
          html.tr do
            html.td do
              concat roster.campaign.name
              html.p(class: "round-caption") { roster.campaign.season.name }
            end
            html.td { roster.effective_on&.iso8601 || "Unknown" }
            html.td { roster.observed_at&.utc&.iso8601 || "Unknown" }
            html.td do
              concat roster.kind
              html.plain " · "
              concat roster.coverage
              html.p(class: "round-caption") do
                concat roster.entity_code.presence || "No roster code"
                html.plain " · "
                concat entry.entity_code.presence || "No entry code"
              end
            end
            html.td { entry.status.presence || "Unknown" }
            html.td { entry.jersey_number.presence || "Unknown" }
            html.td do
              concat render "metadata", source: roster.source, details: roster.details
              html.details do
                html.summary { "Player entry metadata" }
                html.p do
                  html.plain "Source: "
                  concat entry.source.to_json
                end
                html.p do
                  html.plain "Details: "
                  concat entry.details.to_json
                end
              end
            end
          end
        end
      end
    end
  end
end
