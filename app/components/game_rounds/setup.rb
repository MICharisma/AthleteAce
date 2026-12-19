class GameRounds::Setup < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith

  register_value_helper :current_ace
  register_value_helper :ace_signed_in?
  register_output_helper :round_scope_fields
  register_output_helper :hidden_field_tag

  def initialize(setup)
    @setup = setup
    @available = setup.available_count
    @season_suggestion = setup.season_suggestion
  end

  def errors
    return if @setup.errors.empty?

    div(class: "flash-alert", role: "alert") do
      @setup.errors.full_messages.each { |message| p { message } }
    end
  end

  def settings
    form_with url: new_game_round_path, method: :get, class: "round-setup-form", data: { controller: "round-setup" } do |form|
      preserve_scope form
      yield form
    end
  end

  def choose_game(form)
    step "01 · Pick a game" do
      h2(class: "roll-title") { t("roll_call.title") }
      roll_call, other = GameOption::ALL.partition(&:roll_call?)
      div(class: "roll-modes") { game_options form, roll_call }
      details(class: "roll-modes", open: other.any? { |game| game.value == @setup.game_type }) do
        summary { t("roll_call.other") }
        game_options form, other
      end
    end
  end

  def question_topic(form)
    div(class: "round-panel") do
      form.label :fact_type, "Question topic"
      form.select :fact_type, [ [ "Current team", "team" ], [ "Birth city", "birth_city" ], [ "Birth country", "birth_country" ] ], {}, data: { action: "change->round-setup#update" }
      p(class: "round-caption") { "Choices stay within your player scope. At least two different recorded answers are needed." }
    end
  end

  def choose_pace(form)
    step "03 · Set your pace" do
      round_length form
      advance_delay form if flash_cards?
      render GameRounds::Pool.new(@setup, @available, @season_suggestion)
      form.submit "Update setup", class: "tool-button round-update", data: { round_setup_target: "fallback" }
    end
  end

  def start_controls
    div(class: "round-start-dock") do
      div do
        strong { "#{GameRoundSetup::GAMES[@setup.game_type]} · #{pluralize(@setup.question_count, flash_cards? ? 'card' : 'question')}" }
        p(class: "round-caption") { @setup.scope_label }
        suggest_alternatives if @available.zero?
      end
      start_button
    end
  end

  private

  def flash_cards?
    @setup.game_type == "flash_cards"
  end

  def step(title)
    fieldset(class: "round-panel") do
      legend(class: "round-step") { title }
      yield
    end
  end

  def preserve_scope(form)
    [ :conference_id, :division_id, :city_id, :state_id, :player_id, :goal_achievement_id ].each do |key|
      form.hidden_field key, value: @setup.public_send(key) if @setup.public_send(key)
    end
    @setup.player_ids.each do |id|
      hidden_field_tag "player_ids[]", id
    end
  end

  def game_options(form, games)
    div(class: "round-game-options") do
      games.each do |game|
        label(class: "round-option round-game-option") do
          form.radio_button :game_type, game.value, checked: @setup.game_type == game.value, data: { action: "change->round-setup#gameChanged" }
          icon game.picker_icon, size: 24
          span do
            strong { game.name }
            whitespace
            span(class: "round-caption") { game.hint }
          end
        end
      end
    end
  end

  def round_length(form)
    div(class: "round-lengths") do
      GameRound::LENGTHS.each do |length|
        pace_option form, :length, length, length, flash_cards? ? "cards" : "questions"
      end
    end
  end

  def advance_delay(form)
    fieldset(class: "round-delays") do
      legend(class: "round-filter-label") { "Advance" }
      div(class: "round-lengths") do
        GameRoundSetup::DELAYS.each do |delay|
          pace_option form, :delay, delay, delay.zero? ? "Tap" : "#{delay}s", delay.zero? ? "at your pace" : "per card"
        end
      end
      p(class: "round-caption") { "With a delay, each card shows the team, then the position, then moves on. Nothing is scored or saved." }
    end
  end

  def pace_option(form, field, value, amount, units)
    label(class: "round-option") do
      form.radio_button field, value, checked: @setup.public_send(field) == value, data: { action: "change->round-setup#update" }
      strong { amount }
      whitespace
      span { units }
    end
  end

  def suggest_alternatives
    reason = if @season_suggestion
      "No current-team player data for this selection. Choose a roster season to start."
    elsif @setup.practice_filter != "all"
      "No playable questions match this progress filter. Choose All members, another game, or a recorded season."
    else
      "No playable questions in this scope. Review the filters above."
    end
    p(id: "round-start-reason", class: "round-caption", role: "status") { reason }
    if @season_suggestion
      link_to "Use #{@season_suggestion.season.name} · #{pluralize(@season_suggestion.available_count, 'player')}", new_game_round_path(@season_suggestion.scope_params), class: "tool-button round-use-season"
    end
    if @setup.study_scope? && !flash_cards?
      card_scope = @setup.scope_params.merge("game_type" => "flash_cards")
      if GameRoundSetup.new(card_scope.merge("ace" => current_ace)).available_count.positive?
        link_to t("study_list.use_flash_cards"), new_game_round_path(card_scope), class: "tool-button"
      end
    end
  end

  def start_button
    options = { class: "game-button", disabled: @available.zero?, aria: { describedby: ("round-start-reason" if @available.zero?) } }
    if flash_cards?
      form_with url: flash_cards_path, method: :get, namespace: "start_flash_cards", data: { turbo_frame: "_top" } do |form|
        round_scope_fields form.unwrap, @setup, except: [ :game_type ]
        form.submit "Start flash cards", name: nil, **options
      end
    elsif ace_signed_in?
      form_with url: game_rounds_path, namespace: "start_round", data: { turbo_frame: "_top" } do |form|
        round_scope_fields form.unwrap, @setup
        form.submit "Start round", **options
      end
    else
      link_to "Sign in to start", new_ace_session_path, class: "game-button", data: { turbo_frame: "_top" }
    end
  end
end
