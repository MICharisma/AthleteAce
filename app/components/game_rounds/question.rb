class GameRounds::Question < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID
  include Phlex::Rails::Helpers::TurboFrameTag
  include Phlex::Rails::Helpers::ImageTag

  register_value_helper :round_replay_params
  register_value_helper :round_question_prompt
  register_value_helper :round_question_mode
  register_value_helper :round_jersey_caption
  register_output_helper :round_player_portrait
  register_output_helper :entity_avatar

  def initialize(round, stats)
    @round = round
    @stats = stats
    @auto_advance = %w[player_team_match on_the_team].include?(round.game_type)
  end

  def view_template
    @mode = round_question_mode(@round)
    data = {
      controller: "round", round_auto_advance_value: @auto_advance,
      action: "keydown->round#key turbo:submit-start->round#submitting turbo:submit-end->round#submitted"
    }
    div(class: "round-page round-play-page") do
      turbo_frame_tag(dom_id(@round), data: data, tabindex: -1) { yield }
    end
  end

  def alert(message)
    p(role: "alert", class: "flash-alert") { message }
  end

  def replay_notice
    aside(class: "round-panel") do
      p(class: "round-caption") { "This older saved round includes repeated names. A fresh round uses the current pool without padding repeats." }
      link_to "Start a fresh round", new_game_round_path(round_replay_params(@round)), class: "tool-link", data: { turbo_frame: "_top" }
    end
  end

  def scoreboard
    header(class: "round-game-bar") do
      div do
        p(class: "eyebrow") { GameRound::GAMES.fetch(@round.game_type) }
        p(class: "round-scope-summary") { @round.scope_label }
      end
      div(class: "round-game-progress") do
        strong { "#{@round.position + 1} / #{@round.length}" }
        whitespace
        span(class: "round-caption") { "Streak #{@stats[:streak]}" }
      end
    end
    progress(value: @stats[:answered], max: @round.length, aria: { label: "Questions answered" }, class: "round-progress")
  end

  def pause_screen
    section(class: "round-panel round-paused") do
      icon "player-pause", size: 40
      h1(class: "page-title") { "Take a breather" }
      p { "Your questions and answers are saved. Resume whenever you’re ready." }
      button_to "Resume round", resume_game_round_path(@round), class: "game-button"
      link_to "Back to Play", strength_path, class: "tool-link", data: { turbo_frame: "_top" }
    end
  end

  def prompt(subject)
    section(class: ["round-subject", ("roll-subject" if roll_call?)]) do
      p(class: "round-question-prompt") { round_question_prompt(@round) }
      if @mode == "image_recognition"
        photo_prompt
      elsif roll_call?
        render RollCallPrompt.new(@round.question)
      else
        subject_prompt subject
      end
    end
  end

  def choices(attempt)
    render GameRounds::Choices.new(@round, attempt, mode: @mode, spatial: roll_call?)
  end

  def feedback(attempt, miss_count)
    section(class: "round-feedback #{attempt.correct? ? 'round-feedback-correct' : 'round-feedback-wrong'}", role: "status", tabindex: -1, data: { round_target: "feedback" }) do
      h2(class: "profile-section-title") { "#{attempt.correct? ? 'Correct' : 'Not quite'} — #{@round.question.fetch('target_name')}" }
      if attempt.correct?
        p { "Streak #{@stats[:streak]} this round." }
      else
        p(class: "round-miss-count") { "Missed #{miss_count}× on this matchup · Saved to this round’s misses." }
        p { "You can drill it after the round." }
      end
    end
    last = @round.position == @round.length - 1
    button_to last ? "Round summary" : "Next", advance_game_round_path(@round),
      params: { position: @round.position }, class: "game-button round-next", data: { round_target: "next" },
      form: { hidden: @auto_advance, data: { turbo_frame: last ? "_top" : dom_id(@round) } }
  end

  def controls
    footer(class: "round-play-footer") do
      button_to "Pause round", pause_game_round_path(@round), class: "tool-button"
      link_to "New round", new_game_round_path, class: "tool-link", data: { turbo_frame: "_top" }
      whitespace
      span(class: "round-caption") { @auto_advance ? "Keys 1–6 to answer · Advances automatically after 1.5 seconds" : "Keys 1–6 to answer · Enter for next" }
    end
  end

  private

  def roll_call?
    GameRoundSetup::TEAM_GAMES.include?(@mode) || %w[connections name_ciphers].include?(@mode)
  end

  def photo_prompt
    div("data-controller": "photo-question") do
      h1(class: "profile-section-title", "data-round-target": "heading", tabindex: "-1") { "Who is this player?" }
      image_tag @round.question.fetch("subject_photo_url"), alt: "Player to identify", class: "round-recognition-photo", data: {action: "error->photo-question#failed"}
      p(hidden: true, "data-photo-question-target": "error", role: "alert") { "This photo could not load. Pause this round and try another game." }
    end
  end

  def subject_prompt(subject)
    if @mode == "player_team_match"
      round_player_portrait @round.question, subject
    else
      entity_avatar subject, size: :large if subject
    end
    div(class: "round-subject-details") do
      p(class: "eyebrow") do
        case @mode
        when "player_team_match" then "Know the player. Find the team."
        when "on_the_team" then "Yes or no. Stay honest."
        else "Find their place in the league."
        end
      end
      h1(class: "page-title", tabindex: -1, data: { round_target: "heading" }) { @round.question.fetch("subject_name") }
      p(class: "round-caption") { @round.question["subject_position"] } if @round.question["subject_position"].present? && @mode != "on_the_team"
      if @mode != "on_the_team" && (number_caption = round_jersey_caption(@round.question))
        p(class: "round-caption round-number-caption") { number_caption }
      end
    end
  end
end
