output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, contest_display_name(@game)
  html.div(class: "moderation-page people-page") do
    concat link_to "Back to games", admin_games_path, class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · Sports data · Game" }
        html.h1(class: "page-title") { contest_display_name(@game) }
        html.p do
          concat @game.begin_date&.iso8601 || "Date unknown"
          html.plain " · "
          concat @game.entity_code.presence || "No entity code"
        end
        html.p do
          concat @game.venue ? venue_place(@game.venue) : "Venue unknown"
          if @game.venue
            html.plain " · "
            concat venue_basis_note(@game)
          end
        end
      end
    end
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") { "Participants" }
      @contestants.each do |entry|
        html.p do
          concat entry.campaign.name
          html.plain " · "
          concat entry.campaign.season.name
          if entry.side
            html.plain " · "
            concat entry.side.capitalize
          end
        end
      end
      if @contestants.empty?
        html.p { "No recorded participants." }
      end
      html.h2(class: "profile-section-title") { "Competitions" }
      @memberships.each do |membership|
        html.p do
          concat link_to contest_display_name(membership.contest), admin_competition_path(membership.contest)
          html.plain " · "
          concat competition_game_summary(membership)
        end
      end
      if @memberships.empty?
        html.p { "No linked competitions." }
      end
    end
    html.div(class: "page-actions") do
      concat link_to "Appearances", admin_game_path(@game), class: "tool-button", aria: { current: @tab == "appearances" ? "page" : nil }
      concat link_to "Roster entries", admin_game_path(@game, tab: "rosters"), class: "tool-button", aria: { current: @tab == "rosters" ? "page" : nil }
    end
    if @tab == "rosters"
      html.p(class: "round-caption") { "Only observations explicitly referencing this game's entity code and a participating campaign appear here. Same-day rosters and contracts alone do not establish game availability." }
      @rosters.includes(campaign: :team).order(:id).each do |roster|
        html.section(class: "round-panel") do
          html.h2(class: "profile-section-title") do
            concat roster.campaign.name
            html.plain " · "
            concat roster.kind.humanize
          end
          html.p do
            html.plain "Coverage: "
            concat roster.coverage
            html.plain " · Effective: "
            concat roster.effective_on&.iso8601 || "Unknown"
            html.plain " · Observed: "
            concat roster.observed_at&.utc&.iso8601 || "Unknown"
          end
          html.p { roster.entity_code.presence || "No entity code" }
        end
      end
    end
    html.p(class: "round-caption") do
      concat pluralize @pagy.count, @tab == "rosters" ? "recorded roster entry" : "recorded appearance"
      html.plain ". Missing records do not establish absence."
    end
    html.div(class: "data-table") do
      html.table do
        html.thead do
          html.tr do
            html.th { "Player" }
            html.th { "Team" }
            html.th { "Jersey" }
            html.th { @tab == "rosters" ? "Status" : "Starter" }
            html.th { "Recorded details" }
          end
        end
        html.tbody do
          @entries.each do |entry|
            html.tr do
              html.td do
                concat link_to entry.player.name, admin_player_history_path(entry.player)
                html.p(class: "round-caption") { entry.entity_code.presence || "No entity code" }
              end
              html.td { (@tab == "rosters" ? entry.roster : entry.contestant).campaign.name }
              html.td { entry.jersey_number.presence || "Unknown" }
              html.td { @tab == "rosters" ? entry.status.presence || "Unknown" : entry.starter.nil? ? "Unknown" : entry.starter ? "Yes" : "No" }
              html.td { (@tab == "rosters" ? entry.details : entry.statistics).to_json }
            end
          end
        end
      end
    end
    if @entries.empty?
      html.section(class: "round-panel") do
        html.h2 do
          html.plain "No recorded "
          concat @tab == "rosters" ? "roster entries" : "appearances"
          html.plain "."
        end
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
