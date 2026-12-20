class Play::History < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith

  register_output_helper :entity_link
  register_output_helper :entity_avatar
  register_output_helper :history_chart
  register_value_helper :history_game_filter_path
  register_value_helper :history_accuracy

  def initialize(history, tab)
    @history = history
    @tab = tab
  end

  def view_template
    div(class: "history-page") do
      render ResultsFrame.new do
        yield self
      end
    end
  end

  def heading(team)
    render PageHeading.new("Game history", eyebrow: "Your practice") do |title|
      div(class: "history-team-heading") { entity_link(team) } if team
      title.actions do
        link_to strength_path, class: "game-button" do
          icon "player-play", size: 18
          span { "Play again" }
        end
      end
    end
  end

  def filters
    div(class: "history-controls") do
      nav(class: "history-tabs", aria: { label: "History views" }) do
        link_to "Overall", strength_game_attempts_path(game_type: @history.game_type), aria: { current: @tab == "overall" ? "page" : nil }
        link_to "By team", strength_game_attempts_path(view: "teams", game_type: @history.game_type), aria: { current: @tab == "teams" ? "page" : nil }
      end
      form_with url: history_game_filter_path, method: :get, class: "history-filter" do |form|
        form.hidden_field :view, value: @tab
        form.label :game_type, "Game"
        form.select :game_type, [ [ "All games", "" ], *GameHistory::GAMES.map { |value, label| [ label, value ] } ], selected: @history.game_type
        form.submit "Apply", class: "tool-button"
      end
    end
  end

  def weekly_accuracy
    section(class: "history-panel history-accuracy", aria: { labelledby: "history-accuracy-title" }) do
      div(class: "history-panel-heading") do
        div do
          h2(id: "history-accuracy-title", class: "profile-section-title") { "Accuracy · last 7 days" }
          p(class: "history-caption") { "#{(@history.today - 6).strftime('%b %-d')} – #{@history.today.strftime('%b %-d, %Y')} · #{@history.time_zone.tzinfo.identifier}" }
        end
        div(class: "history-score") do
          strong(class: "history-score-value") { history_accuracy(@history.current_week[:accuracy]) }
          whitespace
          span(class: "history-caption") { "#{@history.current_week[:correct]} of #{@history.current_week[:total]} correct" }
        end
      end
      if @history.current_week[:total].positive?
        change = @history.accuracy_change
        p(class: "history-comparison") { change ? "#{change.positive? ? '+' : ''}#{change} pts vs the previous 7 days" : "No attempts in the previous 7 days to compare." }
        history_chart @history.days.last(7)
        p(class: "history-caption history-chart-help") { "Select a point for the day’s results. Gaps mean no attempts." }
      else
        p(class: "history-empty") { "No attempts in the last 7 days. Play a game to start your accuracy trend." }
      end
    end
  end

  def team_actions(team)
    div(class: "history-team-actions") do
      link_to "All teams", strength_game_attempts_path(view: "teams", game_type: @history.game_type), class: "tool-link"
      link_to "Practice Team Match", new_game_round_path(team_id: team.id), class: "tool-button"
    end
  end

  def insights(&)
    div(class: "history-insights", &)
  end

  def team_mixups
    return unless @tab == "overall" && [ nil, "player_team_match", "multiple_choice", "phased_repetition" ].include?(@history.game_type)

    mixups "mixups", "Teams you mix up", "All-time player → team answers · both directions", @history.mixups, "No team mix-ups recorded yet." do |pair|
      teams = pair.fetch(:teams)
      pair_detail teams, pair.fetch(:count) do
        link_to "Drill", new_game_round_path(team_ids: teams.map(&:id)), class: "tool-button",
          aria: { label: "Drill #{teams.map(&:name).join(' and ')}" }
      end
      division = teams.first.division
      p(class: "history-caption") { "Both in #{division.name}" } if division && division == teams.last.division
    end
  end

  def player_mixups
    return unless @tab == "overall" && [ nil, "name_ciphers", "image_recognition", "phased_repetition" ].include?(@history.game_type)

    mixups "player-mixups", "Players you mix up", "All-time name answers · both directions", @history.player_mixups, "No player mix-ups recorded yet." do |pair|
      players = pair.fetch(:players)
      pair_detail players, pair.fetch(:count) do
        link_to "Drill names", new_game_round_path(game_type: "name_ciphers", player_ids: players.map(&:id), include_inactive: true),
          class: "tool-button", aria: { label: "Drill names: #{players.map(&:name).join(' and ')}" }
      end
    end
  end

  def team_standings
    section(class: "history-panel history-teams", aria: { labelledby: "history-teams-title" }) do
      div(class: "history-panel-heading") do
        div do
          h2(id: "history-teams-title", class: "profile-section-title") { "By team, weakest first" }
          p(class: "history-caption") { "All-time accuracy · #{@history.game_type ? GameHistory::GAMES[@history.game_type] : 'all games'}" }
        end
        if @tab == "overall" && @history.team_stats.size > 5
          link_to "All #{@history.team_stats.size}", strength_game_attempts_path(view: "teams", game_type: @history.game_type), class: "tool-link"
        end
      end
      if @history.team_stats.any?
        ul(class: "history-team-list") do
          (@tab == "teams" ? @history.team_stats : @history.team_stats.first(5)).each do |stat|
            li do
              link_to team_strength_game_attempts_path(stat[:team], game_type: @history.game_type), class: "history-team-link" do
                div(class: "history-team-name") do
                  entity_avatar stat[:team]
                  div do
                    span(class: "history-team-title") { stat[:team].name }
                    whitespace
                    span(class: "history-caption") { "#{stat[:correct]} of #{stat[:total]} correct" }
                  end
                end
                whitespace
                strong(class: "history-team-accuracy") { history_accuracy(stat[:accuracy]) }
              end
            end
          end
        end
      else
        p(class: "history-empty") { "Your teams will appear here after you play." }
      end
    end
  end

  def recent_attempts(attempts, pagy)
    section(class: "history-panel", aria: { labelledby: "history-recent-title" }) do
      h2(id: "history-recent-title", class: "profile-section-title") { "Recent attempts" }
      if attempts.any?
        ol(class: "history-attempts") do
          render partial({ partial: "strength/history_attempt", collection: attempts, as: :attempt })
        end
        raw safe(pagy.series_nav)
      else
        p(class: "history-empty") { "No attempts match this history yet." }
      end
    end
  end

  private

  def mixups(key, title, caption, pairs, empty)
    id = "history-#{key}-title"
    section(class: "history-panel", aria: { labelledby: id }) do
      h2(id: id, class: "profile-section-title") { title }
      p(class: "history-caption") { caption }
      if pairs.any?
        ul(class: "history-mixups") do
          pairs.each { |pair| li(class: "history-mixup") { yield pair } }
        end
      else
        p(class: "history-empty") { empty }
      end
    end
  end

  def pair_detail(records, count)
    div(class: "history-pair") do
      entity_link records.first
      span(aria: { hidden: "true" }) { "↔" }
      entity_link records.last
    end
    div(class: "history-mixup-detail") do
      span(class: "history-count") { pluralize count, "mix-up" }
      yield
    end
  end
end
