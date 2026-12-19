output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Sports data · Competitions"
  html.div(class: "moderation-page people-page") do
    html.div(class: "page-actions") do
      concat link_to "Back to sports data", admin_catalog_records_path, class: "tool-link"
      concat link_to "Games", admin_games_path, class: "tool-link"
    end
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · Sports data" }
        html.h1(class: "page-title") { "Competitions" }
        html.p { "Inspect regular seasons, playoffs, cups, and recorded titles." }
      end
    end
    concat(form_with url: admin_competitions_path, method: :get, class: "people-filters" do |form|
      html.div do
        concat form.label :q, "Search competitions"
        concat form.search_field :q, value: @directory.query, maxlength: 80, placeholder: "Name or entity code", class: "account-input"
      end
      html.div do
        concat form.label :kind, "Kind"
        concat form.select :kind, options_for_select(@kinds.map { |kind| [kind.humanize, kind] }, @directory.kind), { include_blank: "All kinds" }, class: "account-input"
      end
      html.div do
        concat form.label :season_id, "Participating season"
        concat form.select :season_id, options_from_collection_for_select(@seasons, :id, :name, @directory.season_id), { include_blank: "All seasons" }, class: "account-input"
      end
      html.div do
        concat form.label :team_id, "Participating team"
        concat form.select :team_id, options_from_collection_for_select(@teams, :id, :name, @directory.team_id), { include_blank: "All teams" }, class: "account-input"
      end
      html.div do
        concat form.label :titles, "Titles"
        concat form.select :titles, options_for_select([["All competitions", ""], ["Recorded awards", "awarded"], ["No recorded awards", "none"]], @directory.titles), {}, class: "account-input"
      end
      html.div(class: "page-actions") do
        concat form.submit "Filter competitions", class: "tool-button"
        concat link_to "Clear", admin_competitions_path, class: "tool-link"
      end
    end)
    html.p(class: "round-caption") do
      concat pluralize @pagy.count, "matching competition"
      html.plain " · Newest dated competitions first. Counts describe recorded data."
    end
    html.div(class: "data-table") do
      html.table do
        html.thead do
          html.tr do
            html.th { "Competition" }
            html.th { "Kind" }
            html.th { "Dates" }
            html.th { "Assigned season" }
            html.th { "Entrants" }
            html.th { "Games" }
            html.th { "Title awards" }
          end
        end
        html.tbody do
          @competitions.each do |competition|
            html.tr do
              html.td do
                concat link_to contest_display_name(competition), admin_competition_path(competition)
                html.p(class: "round-caption") { competition.entity_code.presence || "No entity code" }
              end
              html.td { competition.kind&.humanize.presence || "Unspecified" }
              html.td do
                concat competition.begin_date&.iso8601 || "Unknown start"
                html.plain " · "
                concat competition.end_date&.iso8601 || "Unknown end"
              end
              html.td { competition.season&.name || "Not set" }
              html.td { @entrant_counts.fetch(competition.id, 0) }
              html.td { @game_counts.fetch(competition.id, 0) }
              html.td { @title_counts.fetch(competition.id, 0) }
            end
          end
        end
      end
    end
    if @competitions.empty?
      html.section(class: "round-panel") do
        html.h2 { "No matching competitions." }
        html.p { "Try another name or change the filters." }
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
