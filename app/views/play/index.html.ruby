output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Play"
  html.div(class: "play-home") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "A little practice. A lot more familiar." }
        html.h1(class: "page-title") { "Make names stick." }
      end
      concat link_to "Game history", strength_game_attempts_path, class: "tool-button" if current_ace
    end
    if current_ace
      html.section(class: "play-scoreboard", "aria-label": "Your learning progress") do
        html.div do
          html.span(class: "eyebrow") { "Accuracy · 7 days" }
          html.whitespace
          html.strong { @week[:accuracy] ? "#{@week[:accuracy].round}%" : "—" }
          html.whitespace
          html.span { @week[:total].positive? ? pluralize(@week[:correct], "correct answer") : "Your first answer starts the story" }
        end
        html.div do
          html.span(class: "eyebrow") { "Day streak" }
          html.whitespace
          html.strong { @progress.streaks[:current] }
          html.whitespace
          html.span do
            html.plain "Best "
            concat @progress.streaks[:best]
            html.plain " · "
            concat @progress.time_zone.name
          end
        end
        html.div do
          html.span(class: "eyebrow") { "Names known" }
          html.whitespace
          html.strong { @progress.names_known }
          html.whitespace
          html.span { t("roll_call.known") }
        end
      end
    end
    html.div(class: "play-home-grid #{'play-has-round' if current_ace && @unfinished_rounds.any?}") do
      html.section(class: "play-launch", "aria-labelledby": "play-launch-title") do
        html.div(class: "play-launch-top") do
          html.span(class: "eyebrow") { "Your next ten" }
          concat icon "player-play", size: 40
        end
        html.h2(id: "play-launch-title") do
          html.plain "Meet your"
          html.br
          html.plain "next lineup."
        end
        html.p { "Practice due reviews and missed names first, then players you follow and teams you follow or rate highly." }
        if current_ace
          concat(button_to play_quick_path, class: "game-button" do
            html.plain "Quick round "
            concat icon "arrow-right", size: 20
          end)
        else
          concat link_to "Try one question", play_preview_path, class: "game-button"
          html.p(class: "play-guest-note") { "Try Team Match without an account, then sign in to save your progress." }
        end
        concat link_to "Pick game & scope", new_game_round_path, class: "tool-link"
      end
      html.section(class: "play-panel round-continue", "aria-labelledby": "play-continue-title") do
        html.div(class: "play-section-heading") do
          html.h2(id: "play-continue-title") { "Keep going" }
          concat icon "barbell", size: 24
        end
        if current_ace && @unfinished_rounds.any?
          @unfinished_rounds.each do |round|
            html.div(class: "play-list-row") do
              html.div do
                html.p(class: "eyebrow") { round.paused? ? "Paused" : "In progress" }
                html.h3 { GameRound::GAMES.fetch(round.game_type) }
                html.p { round.scope_label }
                html.p do
                  concat round.game_attempts.size
                  html.plain " of "
                  concat round.length
                  html.plain " answered · "
                  concat time_ago_in_words(round.updated_at)
                  html.plain " ago"
                end
              end
              concat link_to "Continue", game_round_path(round), class: "tool-button", aria: { label: "Continue #{GameRound::GAMES.fetch(round.game_type)}: #{round.scope_label}" }
            end
          end
        else
          html.div(class: "play-empty") do
            concat icon "flag", size: 36
            html.h3 { current_ace ? "A clean slate." : "Your progress has a home." }
            html.p { current_ace ? "Start a round. If you need a break, it will be waiting right here." : "Saved rounds, your recent results, and the quests you choose—all in one place." }
          end
        end
      end
    end
    if @study_targets.present?
      html.section(class: "play-panel", aria: { labelledby: "play-study-title" }) do
        html.div(class: "play-section-heading") do
          html.h2(id: "play-study-title") { t("study_list.title") }
          concat link_to t("study_list.manage"), engagements.engagements_path(kind: :study), class: "tool-link"
        end
        html.ul(class: "play-player-list") do
          @study_targets.each do |target|
            html.li do
              html.div do
                concat link_to target.name, new_game_round_path(Achievement::PRACTICE_SCOPES.fetch(target.class.polymorphic_name) => target.id), class: "play-quest-name"
                html.p { target.is_a?(City) ? target.state.name : target.league.name }
              end
            end
          end
        end
      end
    end
    if current_ace && (@misses.any? || @due_count.positive? || @players_today.any?)
      html.div(class: "play-home-grid") do
        if @misses.any?
          html.section(class: "play-panel play-misses", "aria-labelledby": "play-misses-title") do
            html.div(class: "play-section-heading") do
              html.h2(id: "play-misses-title") { "You keep missing" }
              concat link_to "History", strength_game_attempts_path, class: "tool-link"
            end
            html.p(class: "round-caption") { "All player games · unresolved misses" }
            html.ul(class: "play-player-list") do
              @misses.each do |miss|
                player = miss.fetch(:player)
                html.li do
                  concat entity_avatar player
                  html.div do
                    concat link_to player.display_name, player_path(player), class: "play-quest-name"
                    html.p do
                      concat miss[:team]&.name || "Recorded question"
                      if miss[:season_name].present?
                        html.plain " · "
                        concat miss[:season_name]
                      end
                      if player.current_position.present?
                        html.plain " · "
                        concat player.current_position
                      end
                    end
                    html.span(class: "play-miss-count") do
                      html.plain "Missed "
                      concat miss[:misses]
                      html.plain "×"
                    end
                  end
                end
              end
            end
            concat button_to "Drill these #{@misses.size}", play_drill_misses_path, class: "game-button"
            html.p(class: "round-caption") { "A correct answer clears a name from this list." }
          end
        end
        if @due_count.positive?
          html.section(class: "play-panel", "aria-labelledby": "play-review-title") do
            html.h2(id: "play-review-title", class: "profile-section-title") { "Due for review" }
            html.p do
              concat pluralize @due_count, "question"
              html.plain " ready to revisit."
            end
            concat button_to "Review now", game_rounds_path, params: {game_type: "phased_repetition", include_inactive: true}, class: "game-button"
            html.p(class: "round-caption") { "A miss returns in 10 minutes. Correct answers gradually space reviews farther apart." }
          end
        end
        if @players_today.any?
          html.section(class: "play-panel play-rate-today", "aria-labelledby": "play-rate-title") do
            html.div(class: "play-section-heading") do
              html.h2(id: "play-rate-title") { "Rate who you met" }
              html.span(class: "eyebrow") { "Today’s practice" }
            end
            html.ul(class: "play-player-list") do
              @players_today.each do |player|
                html.li do
                  concat entity_avatar player
                  html.div do
                    html.h3 { player.display_name }
                    html.p { player.team&.name }
                  end
                  concat link_to "Rate", player_path(player, anchor: "player-ratings-title"), class: "tool-button", aria: { label: "Rate #{player.display_name}" }
                end
              end
            end
          end
        end
      end
    end
    if current_ace && @group_overviews.any?
      html.section(class: "play-groups", "aria-labelledby": "play-groups-title") do
        html.div(class: "play-section-heading") do
          html.h2(id: "play-groups-title") { "Your groups" }
          concat link_to "All groups", player_groups_path, class: "tool-link"
        end
        html.p(class: "round-caption") { "Recent group rounds · your lifetime answers for current members." }
        html.div(class: "play-home-grid") { render partial: "player_groups/practice_card", collection: @group_overviews, as: :overview }
      end
    end
    html.section(class: "play-games", "aria-labelledby": "play-games-title") do
      html.div(class: "play-section-heading") do
        html.h2(id: "play-games-title") { "Find your game" }
        html.span(class: "eyebrow") { "One more rep" }
      end
      html.div(class: "play-game-grid") do
        [["Team Match", "Put a team to every player.", "shirt-sport", new_game_round_path(game_type: "player_team_match")], ["On the Team", "Yes or no for one roster.", "shield-check", new_game_round_path(game_type: "on_the_team")], ["Guess the Sport", t("roll_call.team_play.guess_the_sport"), "target", new_game_round_path(game_type: "guess_the_sport")], ["Guess the League", t("roll_call.team_play.guess_the_league"), "tournament", new_game_round_path(game_type: "guess_the_league")], ["Guess the Division", t("roll_call.team_play.guess_the_division"), "tournament", new_game_round_path(game_type: "guess_the_division")], [GameRound::GAMES.fetch("connections"), t("roll_call.description"), "target", new_game_round_path(game_type: "connections")], ["Name Ciphers", "Unscramble the names you know.", "bolt", new_game_round_path(game_type: "name_ciphers")], ["Multiple Choice", "Test recorded player facts.", "target", new_game_round_path(game_type: "multiple_choice")], ["Phased Repetition", "Review names when they are due.", "history", new_game_round_path(game_type: "phased_repetition")], ["Image Recognition", "Put a name to a face.", "photo", new_game_round_path(game_type: "image_recognition")], ["Flash Cards", "See who plays where. No score.", "stack-2", new_game_round_path(game_type: "flash_cards")]].each do |name, description, glyph, path|
          concat(link_to path, class: "play-game-card" do
            concat icon glyph, size: 28
            html.h3 { name }
            html.p { description }
            html.span(class: "play-card-arrow") { icon "arrow-right", size: 22 }
          end)
        end
      end
    end
    html.div(class: "play-home-grid") do
      html.section(class: "play-panel", "aria-labelledby": "play-quests-title") do
        html.div(class: "play-section-heading") do
          html.h2(id: "play-quests-title") { "Your quests" }
          concat link_to "All quests", quests_path, class: "tool-link"
        end
        if current_ace && @active_goals.any?
          @active_goals.each do |goal|
            html.div(class: "play-list-row play-quest-row") do
              concat link_to goal.quest.name, quest_path(goal.quest), class: "play-quest-name"
              concat render "quests/progress", goal: goal
              if (achievement = goal.next_achievement)
                concat link_to "Play next: #{achievement.name}", quest_practice_path(achievement, goal: goal), class: "tool-button"
              end
            end
          end
        else
          html.div(class: "play-empty") do
            concat icon "script", size: 36
            html.h3 { "Pick something to work toward." }
            html.p { "Explore quests built around the teams and players you want to know." }
            concat link_to "Explore quests", quests_path, class: "tool-button"
          end
        end
      end
      html.section(class: "play-panel", "aria-labelledby": "play-results-title") do
        html.div(class: "play-section-heading") do
          html.h2(id: "play-results-title") { "Recent rounds" }
        end
        if current_ace && @recent_rounds.any?
          @recent_rounds.each do |round|
            html.div(class: "play-list-row") do
              html.div do
                html.h3 { GameRound::GAMES.fetch(round.game_type) }
                html.p { round.scope_label }
                html.p do
                  html.plain "Finished "
                  concat time_ago_in_words(round.finished_at)
                  html.plain " ago"
                end
              end
              concat link_to "Results", summary_game_round_path(round), class: "tool-button"
            end
          end
        else
          html.div(class: "play-empty") do
            concat icon "medal", size: 36
            html.h3 { "Your next finish starts here." }
            html.p { "Complete a round to see your results and practice the ones you missed." }
          end
        end
      end
    end
  end
end
