output_buffer << Phlex::HTML.render_in(self) do |html|
  available = @setup.available_count
  season_suggestion = @setup.season_suggestion
  flash_cards = @setup.game_type == "flash_cards"
  if @setup.errors.any?
    html.div(class: "flash-alert", role: "alert") do
      @setup.errors.full_messages.each { |message| html.p { message } }
    end
  end
  concat(form_with url: new_game_round_path, method: :get, class: "round-setup-form", data: { controller: "round-setup" } do |form|
    [:conference_id, :division_id, :city_id, :state_id, :player_id, :goal_achievement_id].each do |key|
      concat form.hidden_field key, value: @setup.public_send(key) if @setup.public_send(key)
    end
    @setup.player_ids.each do |id|
      concat hidden_field_tag "player_ids[]", id
    end
    html.fieldset(class: "round-panel") do
      html.legend(class: "round-step") { "01 · Pick a game" }
      name_games, other_games = [["player_team_match", "Player → team", "shield"], ["on_the_team", "Yes or no for one team", "shield-check"], ["guess_the_sport", t("roll_call.team_games.guess_the_sport"), "target"], ["guess_the_league", t("roll_call.team_games.guess_the_league"), "tournament"], ["guess_the_division", t("roll_call.team_games.guess_the_division"), "target"], ["connections", t("roll_call.description"), "target"], ["name_ciphers", "Unscramble the player’s name", "bolt"], ["multiple_choice", "Four choices about a player", "target"], ["phased_repetition", "Review names when they are due", "history"], ["image_recognition", "Name the face", "shirt-sport"], ["flash_cards", "See each player’s team", "stack-2"]].partition { |value,| %w[connections name_ciphers].include?(value) }
      html.h2(class: "roll-title") { t("roll_call.title") }
      [name_games, other_games].each_with_index do |games, index|
        html.tag(index.zero? ? :div : :details, class: "roll-modes", open: (index == 1 && other_games.assoc(@setup.game_type).present?)) do
          html.summary { t("roll_call.other") } if index == 1
          html.div(class: "round-game-options") do
            games.each do |value, description, glyph|
              html.label(class: "round-option round-game-option") do
                concat form.radio_button :game_type, value, checked: @setup.game_type == value, data: { action: "change->round-setup#gameChanged" }
                concat icon glyph, size: 24
                html.span do
                  html.strong { GameRoundSetup::GAMES.fetch(value) }
                  html.whitespace
                  html.span(class: "round-caption") { description }
                end
              end
            end
          end
        end
      end
    end
    if @setup.game_type == "multiple_choice"
      html.div(class: "round-panel") do
        concat form.label :fact_type, "Question topic"
        concat form.select :fact_type, [["Current team", "team"], ["Birth city", "birth_city"], ["Birth country", "birth_country"]], {}, data: {action: "change->round-setup#update"}
        html.p(class: "round-caption") { "Choices stay within your player scope. At least two different recorded answers are needed." }
      end
    end
    html.fieldset(class: "round-panel") do
      html.legend(class: "round-step") { "02 · Find your scope" }
      if @setup.player_ids.any?
        html.p(class: "round-caption") do
          html.plain "Focused players · "
          concat Player.where(id: @setup.player_ids).by_name.map(&:name).join(" · ")
        end
        concat link_to "Any players", new_game_round_path(@setup.scope_params.except("player_ids")), class: "tool-link", data: { turbo_frame: "_top" }
      end
      html.div(class: "round-season-select") do
        concat form.label :player_group_id, "Player group"
        concat form.collection_select :player_group_id, PlayerGroup.order(:name), :id, :name, { include_blank: "Any players", selected: @setup.player_group_id }, data: { action: "change->round-setup#groupChanged" }
        if @setup.player_group
          concat form.label :practice_filter, "Members to practice"
          concat form.select :practice_filter, GameRoundSetup::PRACTICE_FILTERS.map { |value, label| [label, value] }, { selected: @setup.practice_filter }, data: { action: "change->round-setup#update" }
          html.p(class: "round-caption") { "Progress filters choose the questions. Other members in this scope may appear as answer choices." }
        end
        if @setup.goal_achievement
          html.p(class: "round-caption") { "Practicing the members saved when you adopted this quest." }
          html.p(class: "round-caption") { "Remaining members use your quest progress since adoption." }
        end
        html.p(class: "round-caption") { "Groups include their inactive members. Other filters narrow the group. Team games use the members' current teams." }
        concat link_to "Browse player groups", player_groups_path, class: "tool-link", data: { turbo_frame: "_top" }
      end
      html.p(class: "round-scope-summary") { @setup.scope_label }
      html.fieldset(class: "round-sports") do
        html.legend(class: "round-filter-label") { "Sport" }
        html.div(class: "round-sport-options") do
          html.label(class: "round-option round-sport-option") do
            concat icon "layout-grid", size: 24
            html.span { "All sports" }
            concat form.radio_button :sport_id, "", checked: @setup.sport_id.nil?, data: { action: "change->round-setup#sportChanged" }
          end
          @sports.each do |sport|
            html.label(class: "round-option round-sport-option") do
              concat icon_for_sport sport, size: 24
              html.span { sport.name }
              concat form.radio_button :sport_id, sport.id, checked: @setup.sport_id == sport.id, data: { action: "change->round-setup#sportChanged" }
            end
          end
        end
      end
      html.div(class: "round-scope-selects") do
        html.div do
          concat form.label :league_id, "League"
          concat form.collection_select :league_id, @setup.leagues, :id, :name, { include_blank: @setup.sport ? "All #{@setup.sport.name.downcase} leagues" : "All leagues", selected: @setup.league_id }, data: { action: "change->round-setup#leagueChanged" }
        end
        if @setup.seasonal_game?
          html.div(class: "round-season-select") do
            concat form.label :season_id, "Roster season"
            concat form.collection_select :season_id, @setup.seasons, :id, :name, {include_blank: "Current teams", selected: @setup.season_id}, data: {action: "change->round-setup#seasonChanged"}
            if @setup.season
              html.p(class: "round-caption") { "Uses recorded memberships and roster listings for this season, including players who are inactive today. Coverage may be partial." }
              if !%w[name_ciphers connections].include?(@setup.game_type) && @setup.valid? && @setup.season_pool.ambiguous_count.positive?
                html.p(class: "round-caption") { "#{pluralize(@setup.season_pool.ambiguous_count, 'player')} listed with multiple teams this season left out to keep answers unambiguous." }
              end
            end
          end
        end
      end
      if @setup.conference_id || @setup.division_id || @setup.city_id || @setup.state_id
        html.p(class: "round-caption") { "Focused scope · #{@setup.scope_label}" }
        concat link_to "Choose a different scope", new_game_round_path(game_type: @setup.game_type, length: @setup.length), class: "tool-link"
      end
      html.div(class: "round-team-search") do
        concat form.label :team_query, "Search teams"
        concat form.search_field :team_query, value: @setup.team_query, placeholder: "Team name or abbreviation"
        concat form.submit "Search", class: "tool-button"
      end
      html.div(class: "round-team-selection") do
        html.p(class: "round-caption") { "#{pluralize(@setup.selected_team_ids.size, 'team')} selected · Choose up to 30. Leave all unchecked for any team." }
        html.button(type: "button", class: "tool-button", disabled: @setup.selected_team_ids.empty?, data: { action: "round-setup#anyTeam" }) { "Any team" }
      end
      team_options = @setup.team_options
      ambiguous_names = Team.ambiguous_names(team_options)
      same_league_ambiguous_names = Team.same_league_ambiguous_names(team_options)
      html.div(class: "round-team-options", data: { controller: "spatial", action: "keydown->spatial#move" }, role: "group", aria: { label: "Teams" }) do
        team_options.each do |team|
          html.label(class: "round-option round-team-option") do
            concat round_team_badge team
            html.span(class: "round-team-name") do
              html.strong { team.name }
              if team_name_ambiguous?(team, ambiguous_names: ambiguous_names) && (context_label = team_context_label(team, style: :short, same_league_ambiguous_names: same_league_ambiguous_names)).present?
                html.span(class: "round-caption") { context_label }
              end
              html.span(class: "round-caption") { @setup.selected_team_ids.include?(team.id) ? "Selected" : "Add to round" }
            end
            concat check_box_tag "team_ids[]", team.id, @setup.selected_team_ids.include?(team.id), id: "round_team_#{team.id}", aria: { label: team_display_name(team, context: :auto, ambiguous_names: ambiguous_names, style: :short, same_league_ambiguous_names: same_league_ambiguous_names) }, data: { action: "change->round-setup#update" }
          end
        end
      end
      if team_options.empty?
        html.p(class: "round-team-empty", role: "status") { @setup.team_query.present? ? "No teams match your search. Try a team name or abbreviation." : "No teams recorded in this scope. Try another league or season." }
      end
      html.p(class: "round-caption") { "Showing up to 100 matches plus your selected teams. Search to narrow the list." } if @setup.teams.count > 100
      if @setup.seasonal_game? && !@setup.season_id && !@setup.player_group_id
        html.label(class: "round-inactive") do
          concat form.check_box :include_inactive, { checked: @setup.include_inactive, data: { action: "change->round-setup#update" } }, "true", "false"
          html.span { "Include inactive players" }
        end
      end
    end
    html.fieldset(class: "round-panel") do
      html.legend(class: "round-step") { "03 · Set your pace" }
      html.div(class: "round-lengths") do
        GameRound::LENGTHS.each do |length|
          html.label(class: "round-option") do
            concat form.radio_button :length, length, checked: @setup.length == length, data: { action: "change->round-setup#update" }
            html.strong { length }
            html.whitespace
            html.span { flash_cards ? "cards" : "questions" }
          end
        end
      end
      if flash_cards
        html.fieldset(class: "round-delays") do
          html.legend(class: "round-filter-label") { "Advance" }
          html.div(class: "round-lengths") do
            GameRoundSetup::DELAYS.each do |delay|
              html.label(class: "round-option") do
                concat form.radio_button :delay, delay, checked: @setup.delay == delay, data: { action: "change->round-setup#update" }
                html.strong { delay.zero? ? "Tap" : "#{delay}s" }
                html.whitespace
                html.span { delay.zero? ? "at your pace" : "per card" }
              end
            end
          end
          html.p(class: "round-caption") { "With a delay, each card shows the team, then the position, then moves on. Nothing is scored or saved." }
        end
      end
      html.p(class: "round-caption") { "#{pluralize available, @setup.team_game? ? 'team' : 'player'} available." }
      if @setup.team_game?
        html.p(class: "round-caption") { t("roll_call.team_setup.#{@setup.game_type}") }
      elsif @setup.game_type == "on_the_team"
        html.p(class: "round-caption") { "Pick one team. Questions mix that roster with other players from the same league. Answer yes or no." }
      end
      html.p(class: "round-caption") { "Choose the original name from up to four options. At least two distinct player names are needed." } if @setup.game_type == "name_ciphers"
      if available.positive? && @setup.seasonal_game?
        html.details(class: "round-pool-coverage") do
          html.summary(class: "round-caption") { "See the player pool by team" }
          html.ul do
            @setup.pool_coverage.each do |entry|
              html.li(class: "round-caption") { "#{entry.fetch(:team)&.name || 'Unassigned players'} · #{pluralize(entry.fetch(:count), 'player')}" }
            end
          end
          html.p(class: "round-caption") { "Recorded players only; some rosters are samples. Multi-team rounds spread picks across these teams as far as the pool allows, without repeating a player." }
        end
      end
      if available.positive? && available < @setup.length.to_i
        html.p(class: "round-caption") { "This round will have #{pluralize(@setup.question_count, 'question')}. This pool is smaller than your chosen length, so names won’t repeat to fill it. Choose more teams or another season for more variety." }
      elsif available.zero?
        html.p(class: "round-caption") { season_suggestion ? "Choose a recorded roster season below to use the player lists for these teams." : "Try another season or a broader scope. A playable question needs at least two answer choices." }
      end
      if @setup.game_type == "phased_repetition"
        html.p(class: "round-caption") { "Misses return in 10 minutes. Correct answers return after 1, 3, 7, 14, then 30 days. Only due questions in this scope appear." }
      elsif @setup.game_type == "image_recognition"
        html.p(class: "round-caption") { "Only players with recorded photos are available. At least two distinct player names are needed. No other teams are substituted when this scope has no photos." }
      end
      concat form.submit "Update setup", class: "tool-button round-update", data: { round_setup_target: "fallback" }
    end
  end)
  html.div(class: "round-start-dock") do
    html.div do
      html.strong { "#{GameRoundSetup::GAMES[@setup.game_type]} · #{pluralize(@setup.question_count, flash_cards ? 'card' : 'question')}" }
      html.p(class: "round-caption") { @setup.scope_label }
      if available.zero?
        reason = if season_suggestion
          "No current-team player data for this selection. Choose a roster season to start."
        elsif @setup.practice_filter != "all"
          "No playable questions match this progress filter. Choose All members, another game, or a recorded season."
        else
          "No playable questions in this scope. Review the filters above."
        end
        html.p(id: "round-start-reason", class: "round-caption", role: "status") { reason }
        if season_suggestion
          concat link_to "Use #{season_suggestion.season.name} · #{pluralize(season_suggestion.available_count, 'player')}", new_game_round_path(season_suggestion.scope_params), class: "tool-button round-use-season"
        end
        if @setup.study_scope? && !flash_cards
          card_scope = @setup.scope_params.merge("game_type" => "flash_cards")
          if GameRoundSetup.new(card_scope.merge("ace" => current_ace)).available_count.positive?
            concat link_to t("study_list.use_flash_cards"), new_game_round_path(card_scope), class: "tool-button"
          end
        end
      end
    end
    if flash_cards
      concat(form_with url: flash_cards_path, method: :get, namespace: "start_flash_cards", data: { turbo_frame: "_top" } do |form|
        concat round_scope_fields form, @setup, except: [:game_type]
        concat form.submit "Start flash cards", name: nil, class: "game-button", disabled: available.zero?, aria: { describedby: available.zero? ? "round-start-reason" : nil }
      end)
    elsif ace_signed_in?
      concat(form_with url: game_rounds_path, namespace: "start_round", data: { turbo_frame: "_top" } do |form|
        concat round_scope_fields form, @setup
        concat form.submit "Start round", class: "game-button", disabled: available.zero?, aria: { describedby: available.zero? ? "round-start-reason" : nil }
      end)
    else
      concat link_to "Sign in to start", new_ace_session_path, class: "game-button", data: { turbo_frame: "_top" }
    end
  end
end
