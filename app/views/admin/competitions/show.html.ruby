output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, contest_display_name(@competition)
  html.div(class: "moderation-page people-page") do
    concat link_to "Back to competitions", admin_competitions_path, class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · Sports data · Competition" }
        html.h1(class: "page-title") { contest_display_name(@competition) }
        html.p do
          concat @competition.kind&.humanize.presence || "Unspecified kind"
          html.plain " · "
          concat @competition.entity_code.presence || "No entity code"
        end
      end
    end
    html.section(class: "round-panel") do
      html.p do
        html.plain "Context: "
        concat @competition.context.name
      end
      html.p do
        html.plain "Assigned season: "
        concat @competition.season&.name || "Not set"
      end
      html.p do
        concat @competition.begin_date&.iso8601 || "Unknown start"
        html.plain " · "
        concat @competition.end_date&.iso8601 || "Unknown end"
      end
      if @competition.description.present?
        html.p { @competition.description }
      end
      html.p do
        concat pluralize @entrant_count, "recorded entrant"
        html.plain " · "
        concat pluralize @game_count, "linked game"
        html.plain " · "
        concat pluralize @title_count, "recorded title award"
      end
      concat link_to "View games", admin_games_path(competition_id: @competition.id), class: "tool-button"
    end
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") { "Format rules" }
      if @competition.format_rules.empty?
        html.p { "No recorded format rules." }
      else
        html.ul do
          @competition.format_rules.fetch("rounds", []).each do |round|
            html.li do
              concat round["name"].presence || round["key"].humanize
              if round["best_of"]
                html.plain " · Best of "
                concat round["best_of"]
              end
            end
          end
        end
        html.details do
          html.summary { "All recorded rules" }
          html.div(class: "data-table") do
            html.pre { JSON.pretty_generate(@competition.format_rules) }
          end
        end
      end
    end
    html.div(class: "page-actions") do
      concat link_to "Entrants", admin_competition_path(@competition), class: "tool-button", aria: { current: @tab == "entrants" ? "page" : nil }
      concat link_to "Title awards", admin_competition_path(@competition, tab: "titles"), class: "tool-button", aria: { current: @tab == "titles" ? "page" : nil }
    end
    html.p(class: "round-caption") { "Entrants use their recorded campaigns and seasons. Titles appear only when an award record exists; standings and legacy champion fields do not create awards." }
    html.div(class: "data-table") do
      html.table do
        html.thead do
          html.tr do
            if @tab == "titles"
              html.th { "Title" }
              html.th { "Recipient" }
              html.th { "Season" }
              html.th { "Awarded on" }
            else
              html.th { "Campaign" }
              html.th { "Season" }
              html.th { "Placing" }
              html.th { "Wins" }
              html.th { "Losses" }
            end
          end
        end
        html.tbody do
          @records.each do |record|
            if @tab == "titles"
              html.tr do
                html.td do
                  concat record.name
                  html.p(class: "round-caption") do
                    concat record.key
                    html.plain " · "
                    concat record.entity_code.presence || "No entity code"
                  end
                end
                html.td { [ record.player&.display_name, record.winner&.campaign&.name ].compact.join(" · ") }
                html.td { (record.winner&.campaign&.season || @competition.season)&.name || "Unknown" }
                html.td { record.awarded_on&.iso8601 || "Unknown" }
              end
            else
              html.tr do
                html.td do
                  concat link_to record.campaign.name, team_path(record.campaign.team, side: "admin")
                  html.p(class: "round-caption") { record.entity_code.presence || "No entity code" }
                end
                html.td { record.campaign.season.name }
                html.td { record.placing || "Unknown" }
                html.td { record.wins || "Unknown" }
                html.td { record.losses || "Unknown" }
              end
            end
          end
        end
      end
    end
    if @records.empty?
      html.section(class: "round-panel") do
        html.h2 do
          html.plain "No recorded "
          concat @tab == "titles" ? "title awards" : "entrants"
          html.plain "."
        end
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
