output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p(class: "round-caption") { "Stints describe team assignments. An unknown end date is not proof of a current assignment or game availability." }
  html.div(class: "data-table") do
    html.table do
      html.thead do
        html.tr do
          html.th { "Team" }
          html.th { "Start" }
          html.th { "End" }
          html.th { "Status" }
          html.th { "Contract" }
          html.th { "Linked transactions" }
          html.th { "Recorded metadata" }
        end
      end
      html.tbody do
        @records.each do |stint|
          html.tr do
            html.td do
              concat stint.team.name_on stint.start_date
              html.p(class: "round-caption") { stint.entity_code.presence || "No entity code" }
            end
            html.td { stint.start_date&.iso8601 || "Unknown" }
            html.td { stint.end_date&.iso8601 || "Unknown" }
            html.td { stint.status.presence || "Unknown" }
            html.td do
              if stint.contract
                concat stint.contract.organization.name
                html.p(class: "round-caption") { stint.contract.entity_code.presence || "Contract ##{stint.contract_id}" }
              else
                html.plain "Not linked"
              end
            end
            html.td do
              { "Start" => stint.start_transaction, "End" => stint.end_transaction }.each do |label, event|
                html.p do
                  concat label
                  html.plain ": "
                  if event
                    concat event.kind
                    html.plain " · "
                    concat event.effective_on&.iso8601 || "Date unknown"
                    html.plain " · "
                    concat event.entity_code.presence || "Transaction ##{event.id}"
                  else
                    html.plain "Not linked"
                  end
                end
              end
            end
            html.td { render "metadata", source: stint.source, details: stint.details }
          end
        end
      end
    end
  end
end
