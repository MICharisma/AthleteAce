output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @team ? "#{@team.name} · Game history" : "Game history"
  html.div(class: "history-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Your practice" }
        html.h1(class: "page-title") { "Game history" }
        html.div(class: "history-team-heading") { entity_link(@team) } if @team
      end
      concat(link_to strength_path, class: "game-button" do
        concat icon "player-play", size: 18
        html.span { "Play again" }
      end)
    end
    html.div(class: "history-controls") do
      html.nav(class: "history-tabs", aria: { label: "History views" }) do
        concat link_to "Overall", strength_game_attempts_path(game_type: @history.game_type), aria: { current: @history_tab == "overall" ? "page" : nil }
        concat link_to "By team", strength_game_attempts_path(view: "teams", game_type: @history.game_type), aria: { current: @history_tab == "teams" ? "page" : nil }
      end
      concat(form_with url: history_game_filter_path, method: :get, class: "history-filter" do |form|
        concat form.hidden_field :view, value: @history_tab
        concat form.label :game_type, "Game"
        concat form.select :game_type, [["All games", ""], *GameHistory::GAMES.map { |value, label| [label, value] }], selected: @history.game_type
        concat form.submit "Apply", class: "tool-button"
      end)
    end
    html.section(class: "history-panel history-accuracy", aria: { labelledby: "history-accuracy-title" }) do
      html.div(class: "history-panel-heading") do
        html.div do
          html.h2(id: "history-accuracy-title", class: "profile-section-title") { "Accuracy · last 7 days" }
          html.p(class: "history-caption") { "#{(@history.today - 6).strftime('%b %-d')} – #{@history.today.strftime('%b %-d, %Y')} · #{@history.time_zone.tzinfo.identifier}" }
        end
        html.div(class: "history-score") do
          html.strong(class: "history-score-value") { history_accuracy(@history.current_week[:accuracy]) }
          html.whitespace
          html.span(class: "history-caption") { "#{@history.current_week[:correct]} of #{@history.current_week[:total]} correct" }
        end
      end
      if @history.current_week[:total].positive?
        change = @history.accuracy_change
        html.p(class: "history-comparison") { change ? "#{change.positive? ? '+' : ''}#{change} pts vs the previous 7 days" : "No attempts in the previous 7 days to compare." }
        concat history_chart @history.days.last(7)
        html.p(class: "history-caption history-chart-help") { "Select a point for the day’s results. Gaps mean no attempts." }
      else
        html.p(class: "history-empty") { "No attempts in the last 7 days. Play a game to start your accuracy trend." }
      end
    end
    if @team
      html.div(class: "history-team-actions") do
        concat link_to "All teams", strength_game_attempts_path(view: "teams", game_type: @history.game_type), class: "tool-link"
        concat link_to "Practice Team Match", new_game_round_path(team_id: @team.id), class: "tool-button"
      end
    else
      html.div(class: "history-insights") do
        if @history_tab == "overall" && [nil, "player_team_match", "multiple_choice", "phased_repetition"].include?(@history.game_type)
          html.section(class: "history-panel", aria: { labelledby: "history-mixups-title" }) do
            html.h2(id: "history-mixups-title", class: "profile-section-title") { "Teams you mix up" }
            html.p(class: "history-caption") { "All-time player → team answers · both directions" }
            if @history.mixups.any?
              html.ul(class: "history-mixups") do
                @history.mixups.each do |pair|
                  html.li(class: "history-mixup") do
                    html.div(class: "history-pair") do
                      concat entity_link pair[:teams].first
                      html.span(aria: { hidden: "true" }) { "↔" }
                      concat entity_link pair[:teams].last
                    end
                    html.div(class: "history-mixup-detail") do
                      html.span(class: "history-count") { pluralize(pair[:count], "mix-up") }
                      concat link_to "Drill", new_game_round_path(team_ids: pair[:teams].map(&:id)), class: "tool-button",
                        aria: { label: "Drill #{pair[:teams].map(&:name).join(' and ')}" }
                    end
                    division = pair[:teams].first.division
                    html.p(class: "history-caption") { "Both in #{division.name}" } if division && division == pair[:teams].last.division
                  end
                end
              end
            else
              html.p(class: "history-empty") { "No team mix-ups recorded yet." }
            end
          end
        end
        if @history_tab == "overall" && [nil, "name_ciphers", "image_recognition", "phased_repetition"].include?(@history.game_type)
          html.section(class: "history-panel", "aria-labelledby": "history-player-mixups-title") do
            html.h2(id: "history-player-mixups-title", class: "profile-section-title") { "Players you mix up" }
            html.p(class: "history-caption") { "All-time name answers · both directions" }
            if @history.player_mixups.any?
              html.ul(class: "history-mixups") do
                @history.player_mixups.each do |pair|
                  html.li(class: "history-mixup") do
                    html.div(class: "history-pair") do
                      concat entity_link pair[:players].first
                      html.span("aria-hidden": "true") { "↔" }
                      concat entity_link pair[:players].last
                    end
                    html.div(class: "history-mixup-detail") do
                      html.span(class: "history-count") { pluralize pair[:count], "mix-up" }
                      concat link_to "Drill names", new_game_round_path(game_type: "name_ciphers", player_ids: pair[:players].map(&:id), include_inactive: true), class: "tool-button", aria: { label: "Drill names: #{pair[:players].map(&:name).join(' and ')}" }
                    end
                  end
                end
              end
            else
              html.p(class: "history-empty") { "No player mix-ups recorded yet." }
            end
          end
        end
        html.section(class: "history-panel history-teams", aria: { labelledby: "history-teams-title" }) do
          html.div(class: "history-panel-heading") do
            html.div do
              html.h2(id: "history-teams-title", class: "profile-section-title") { "By team, weakest first" }
              html.p(class: "history-caption") { "All-time accuracy · #{@history.game_type ? GameHistory::GAMES[@history.game_type] : 'all games'}" }
            end
            if @history_tab == "overall" && @history.team_stats.size > 5
              concat link_to "All #{@history.team_stats.size}", strength_game_attempts_path(view: "teams", game_type: @history.game_type), class: "tool-link"
            end
          end
          if @history.team_stats.any?
            html.ul(class: "history-team-list") do
              (@history_tab == "teams" ? @history.team_stats : @history.team_stats.first(5)).each do |stat|
                html.li do
                  concat(link_to team_strength_game_attempts_path(stat[:team], game_type: @history.game_type), class: "history-team-link" do
                    html.div(class: "history-team-name") do
                      concat entity_avatar stat[:team]
                      html.div do
                        html.span(class: "history-team-title") { stat[:team].name }
                        html.whitespace
                        html.span(class: "history-caption") { "#{stat[:correct]} of #{stat[:total]} correct" }
                      end
                    end
                    html.whitespace
                    html.strong(class: "history-team-accuracy") { history_accuracy(stat[:accuracy]) }
                  end)
                end
              end
            end
          else
            html.p(class: "history-empty") { "Your teams will appear here after you play." }
          end
        end
      end
    end
    html.section(class: "history-panel", aria: { labelledby: "history-recent-title" }) do
      html.h2(id: "history-recent-title", class: "profile-section-title") { "Recent attempts" }
      if @game_attempts.any?
        html.ol(class: "history-attempts") { render partial: "strength/history_attempt", collection: @game_attempts, as: :attempt }
        concat raw(@pagy.series_nav)
      else
        html.p(class: "history-empty") { "No attempts match this history yet." }
      end
    end
  end
end
