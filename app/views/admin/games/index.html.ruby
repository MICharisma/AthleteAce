output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Sports data · Games"
  html.div(class: "moderation-page people-page") do
    concat link_to "Back to sports data", admin_catalog_records_path, class: "tool-link"
    concat link_to "Competitions", admin_competitions_path, class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · Sports data" }
        html.h1(class: "page-title") { "Games" }
        html.p { "Inspect schedules and recorded participation." }
      end
    end
    concat(form_with url: admin_games_path, method: :get, class: "people-filters" do |form|
      html.div do
        concat form.label :q, "Search games"
        concat form.search_field :q, value: @directory.query, maxlength: 80, placeholder: "Name or entity code", class: "account-input"
      end
      html.div do
        concat form.label :competition_id, "Competition"
        concat form.select :competition_id, options_from_collection_for_select(@competitions, :id, :name, @directory.competition_id), { include_blank: "All competitions" }, class: "account-input"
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
        concat form.label :from, "From date"
        concat form.date_field :from, value: @directory.from, class: "account-input"
      end
      html.div do
        concat form.label :to, "Through date"
        concat form.date_field :to, value: @directory.to, class: "account-input"
      end
      html.div do
        concat form.label :participation, "Appearances"
        concat form.select :participation, options_for_select([["All games", ""], ["Recorded appearances", "recorded"], ["No recorded appearances", "missing"]], @directory.participation), {}, class: "account-input"
      end
      html.div(class: "page-actions") do
        concat form.submit "Filter games", class: "tool-button"
        concat link_to "Clear", admin_games_path, class: "tool-link"
      end
    end)
    html.p(class: "round-caption") do
      concat pluralize @pagy.count, "matching game"
      html.plain " · Newest dated games first. No recorded appearances does not establish that nobody played."
    end
    html.div(class: "data-table") do
      html.table do
        html.thead do
          html.tr do
            html.th { "Game" }
            html.th { "Date" }
            html.th { "Teams and seasons" }
            html.th { "Competitions" }
            html.th { "Recorded appearances" }
          end
        end
        html.tbody do
          @games.each do |game|
            html.tr do
              html.td do
                concat link_to contest_display_name(game), admin_game_path(game)
                html.p(class: "round-caption") { game.entity_code.presence || "No entity code" }
              end
              html.td { game.begin_date&.iso8601 || "Unknown" }
              html.td do
                game.contestants.sort_by(&:id).each do |entry|
                  html.p do
                    concat entry.campaign.name
                    html.plain " · "
                    concat entry.campaign.season.name
                  end
                end
                if game.contestants.empty?
                  html.plain "No recorded participants"
                end
              end
              html.td do
                game.competition_memberships.sort_by(&:id).each do |membership|
                  html.p do
                    concat link_to contest_display_name(membership.contest), admin_competition_path(membership.contest)
                    html.plain " · "
                    concat competition_game_summary(membership)
                  end
                end
                if game.competition_memberships.empty?
                  html.plain "Unlinked"
                end
              end
              html.td { @appearance_counts.fetch(game.id, 0) }
            end
          end
        end
      end
    end
    if @games.empty?
      html.section(class: "round-panel") do
        html.h2 { "No matching games." }
        html.p { "Try another name or change the filters." }
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
