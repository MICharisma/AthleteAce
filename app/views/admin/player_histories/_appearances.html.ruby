output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div(class: "data-table") do
    html.table do
      html.thead do
        html.tr do
          html.th { "Game" }
          html.th { "Date" }
          html.th { "Campaign" }
          html.th { "Jersey" }
          html.th { "Starter" }
          html.th { "Statistics" }
          html.th { "Recorded metadata" }
        end
      end
      html.tbody do
        @records.each do |appearance|
          game = appearance.contestant.contest
          html.tr do
            html.td do
              concat link_to contest_display_name(game), admin_game_path(game)
              html.p(class: "round-caption") { appearance.entity_code.presence || "No entity code" }
            end
            html.td { game.begin_date&.iso8601 || "Unknown" }
            html.td do
              concat appearance.contestant.campaign.name
              html.p(class: "round-caption") { appearance.contestant.campaign.season.name }
            end
            html.td { appearance.jersey_number.presence || "Unknown" }
            html.td { appearance.starter.nil? ? "Unknown" : appearance.starter ? "Yes" : "No" }
            html.td { appearance.statistics.to_json }
            html.td { render "metadata", source: appearance.source, details: appearance.details }
          end
        end
      end
    end
  end
end
