output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p(class: "round-caption") { "Number assignments belong to a player and team over an inclusive date range. Missing bounds are open-ended in this model. A number assignment does not establish team membership, availability, or an actual appearance." }
  html.div(class: "data-table") do
    html.table do
      html.thead do
        html.tr do
          html.th { "Team" }
          html.th { "Number" }
          html.th { "From" }
          html.th { "Through" }
          html.th { "Recorded metadata" }
        end
      end
      html.tbody do
        @records.each do |assignment|
          html.tr do
            html.td do
              concat assignment.team.name_on assignment.start_date
              html.p(class: "round-caption") { assignment.entity_code.presence || "No entity code" }
            end
            html.td { assignment.number }
            html.td { assignment.start_date&.iso8601 || "Open start" }
            html.td { assignment.end_date&.iso8601 || "Open end" }
            html.td { render "metadata", source: assignment.source, details: assignment.details }
          end
        end
      end
    end
  end
end
