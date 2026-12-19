class GameRounds::Scope < ApplicationComponent
  register_output_helper :icon_for_sport
  register_output_helper :round_team_badge
  register_output_helper :check_box_tag
  register_value_helper :team_name_ambiguous?
  register_value_helper :team_context_label
  register_value_helper :team_display_name

  def initialize(setup, form, sports)
    @setup, @form, @sports = setup, form, sports
  end

  def view_template
    fieldset(class: "round-panel") do
      legend(class: "round-step") { "02 · Find your scope" }
      focused_players if @setup.player_ids.any?
      player_group
      p(class: "round-scope-summary") { @setup.scope_label }
      sport_options
      league_and_season
      focused_scope if @setup.conference_id || @setup.division_id || @setup.city_id || @setup.state_id
      team_search
      team_options
      include_inactive if @setup.seasonal_game? && !@setup.season_id && !@setup.player_group_id
    end
  end

  private

  def focused_players
    p(class: "round-caption") do
      plain "Focused players · "
      plain Player.where(id: @setup.player_ids).by_name.map(&:name).join(" · ")
    end
    link_to "Any players", new_game_round_path(@setup.scope_params.except("player_ids")), class: "tool-link", data: { turbo_frame: "_top" }
  end

  def player_group
    div(class: "round-season-select") do
      @form.label :player_group_id, "Player group"
      @form.collection_select :player_group_id, PlayerGroup.order(:name), :id, :name, { include_blank: "Any players", selected: @setup.player_group_id }, data: { action: "change->round-setup#groupChanged" }
      if @setup.player_group
        @form.label :practice_filter, "Members to practice"
        @form.select :practice_filter, GameRoundSetup::PRACTICE_FILTERS.map { |value, label| [ label, value ] }, { selected: @setup.practice_filter }, data: { action: "change->round-setup#update" }
        p(class: "round-caption") { "Progress filters choose the questions. Other members in this scope may appear as answer choices." }
      end
      if @setup.goal_achievement
        p(class: "round-caption") { "Practicing the members saved when you adopted this quest." }
        p(class: "round-caption") { "Remaining members use your quest progress since adoption." }
      end
      p(class: "round-caption") { "Groups include their inactive members. Other filters narrow the group. Team games use the members' current teams." }
      link_to "Browse player groups", player_groups_path, class: "tool-link", data: { turbo_frame: "_top" }
    end
  end

  def sport_options
    fieldset(class: "round-sports") do
      legend(class: "round-filter-label") { "Sport" }
      div(class: "round-sport-options") do
        label(class: "round-option round-sport-option") do
          icon "layout-grid", size: 24
          span { "All sports" }
          @form.radio_button :sport_id, "", checked: @setup.sport_id.nil?, data: { action: "change->round-setup#sportChanged" }
        end
        @sports.each do |sport|
          label(class: "round-option round-sport-option") do
            icon_for_sport sport, size: 24
            span { sport.name }
            @form.radio_button :sport_id, sport.id, checked: @setup.sport_id == sport.id, data: { action: "change->round-setup#sportChanged" }
          end
        end
      end
    end
  end

  def league_and_season
    div(class: "round-scope-selects") do
      div do
        @form.label :league_id, "League"
        @form.collection_select :league_id, @setup.leagues, :id, :name, { include_blank: @setup.sport ? "All #{@setup.sport.name.downcase} leagues" : "All leagues", selected: @setup.league_id }, data: { action: "change->round-setup#leagueChanged" }
      end
      if @setup.seasonal_game?
        div(class: "round-season-select") do
          @form.label :season_id, "Roster season"
          @form.collection_select :season_id, @setup.seasons, :id, :name, { include_blank: "Current teams", selected: @setup.season_id }, data: { action: "change->round-setup#seasonChanged" }
          if @setup.season
            p(class: "round-caption") { "Uses recorded memberships and roster listings for this season, including players who are inactive today. Coverage may be partial." }
            if !%w[name_ciphers connections].include?(@setup.game_type) && @setup.valid? && @setup.season_pool.ambiguous_count.positive?
              p(class: "round-caption") { "#{pluralize(@setup.season_pool.ambiguous_count, 'player')} listed with multiple teams this season left out to keep answers unambiguous." }
            end
          end
        end
      end
    end
  end

  def focused_scope
    p(class: "round-caption") { "Focused scope · #{@setup.scope_label}" }
    link_to "Choose a different scope", new_game_round_path(game_type: @setup.game_type, length: @setup.length), class: "tool-link"
  end

  def team_search
    div(class: "round-team-search") do
      @form.label :team_query, "Search teams"
      @form.search_field :team_query, value: @setup.team_query, placeholder: "Team name or abbreviation"
      @form.submit "Search", class: "tool-button"
    end
    div(class: "round-team-selection") do
      p(class: "round-caption") { "#{pluralize(@setup.selected_team_ids.size, 'team')} selected · Choose up to 30. Leave all unchecked for any team." }
      button(type: "button", class: "tool-button", disabled: @setup.selected_team_ids.empty?, data: { action: "round-setup#anyTeam" }) { "Any team" }
    end
  end

  def team_options
    teams = @setup.team_options
    @ambiguous = Team.ambiguous_names(teams)
    @same_league = Team.same_league_ambiguous_names(teams)
    div(class: "round-team-options", data: { controller: "spatial", action: "keydown->spatial#move" }, role: "group", aria: { label: "Teams" }) do
      teams.each { |team| team_option team }
    end
    if teams.empty?
      p(class: "round-team-empty", role: "status") { @setup.team_query.present? ? "No teams match your search. Try a team name or abbreviation." : "No teams recorded in this scope. Try another league or season." }
    end
    p(class: "round-caption") { "Showing up to 100 matches plus your selected teams. Search to narrow the list." } if @setup.teams.count > 100
  end

  def team_option(team)
    selected = @setup.selected_team_ids.include?(team.id)
    name = team_display_name(team, context: :auto, ambiguous_names: @ambiguous, style: :short, same_league_ambiguous_names: @same_league)
    label(class: "round-option round-team-option") do
      round_team_badge team
      span(class: "round-team-name") do
        strong { team.name }
        if team_name_ambiguous?(team, ambiguous_names: @ambiguous)
          context_label = team_context_label(team, style: :short, same_league_ambiguous_names: @same_league)
          span(class: "round-caption") { context_label } if context_label.present?
        end
        span(class: "round-caption") { selected ? "Selected" : "Add to round" }
      end
      check_box_tag "team_ids[]", team.id, selected, id: "round_team_#{team.id}", aria: { label: name }, data: { action: "change->round-setup#update" }
    end
  end

  def include_inactive
    label(class: "round-inactive") do
      @form.check_box :include_inactive, { checked: @setup.include_inactive, data: { action: "change->round-setup#update" } }, "true", "false"
      span { "Include inactive players" }
    end
  end
end
