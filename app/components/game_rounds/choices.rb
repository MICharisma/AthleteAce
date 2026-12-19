class GameRounds::Choices < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith
  include Phlex::Rails::Helpers::ButtonTag

  register_value_helper :round_choice_class
  register_value_helper :round_correct_choice_id
  register_output_helper :round_answer_badge

  def initialize(round, attempt, mode:, spatial:)
    @round = round
    @attempt = attempt
    @mode = mode
    @spatial = spatial
  end

  def view_template
    form_with url: answer_game_round_path(@round) do |form|
      form.hidden_field :position, value: @round.position
      classes = [ "round-choices", ("round-name-choices" if @spatial), ("round-boolean-choices" if @mode == "on_the_team") ]
      data = @spatial ? { controller: "spatial", action: "keydown->spatial#move" } : {}
      div(class: classes, data: data) do
        @round.question.fetch("choices").each_with_index { |choice, index| answer_button choice, index }
      end
      button_tag "I don’t know — show me", type: "submit", name: "choice_id", value: "", class: "tool-link round-skip", disabled: @attempt.present?
    end
  end

  private

  def answer_button(choice, index)
    button_tag type: "submit", name: "choice_id", value: choice.fetch("id"), disabled: @attempt.present?,
      class: round_choice_class(choice, @attempt, @round.question), data: { round_target: "choice" } do
      span(class: "round-choice-key", aria: { hidden: "true" }) { index + 1 }
      if %w[connections name_ciphers multiple_choice image_recognition on_the_team].include?(@mode)
        name_answer choice
      elsif @mode == "player_team_match" || GameRoundSetup::TEAM_GAMES.include?(@mode)
        team_answer choice
      else
        abbreviated_answer choice
      end
      choice_status choice if @attempt
    end
  end

  def name_answer(choice)
    strong(class: "round-choice-name") { choice.fetch("name") }
    whitespace
    span(class: "round-caption") { choice["league_context"] } if choice["league_context"].present?
  end

  def team_answer(choice)
    span(class: "round-team-answer") do
      round_answer_badge choice
      span(class: "round-answer-identity") do
        if choice["territory"].present? && choice["mascot"].present?
          span(class: "round-answer-territory") { choice.fetch("territory") }
          whitespace
          strong(class: "round-answer-club") { choice.fetch("mascot") }
        else
          strong(class: "round-answer-club") { choice.fetch("name") }
        end
        span(class: "round-caption") { choice["league_context"] } if choice["league_context"].present?
      end
    end
  end

  def abbreviated_answer(choice)
    strong(class: "round-choice-abbreviation") { choice["abbreviation"].presence || choice.fetch("name") }
    whitespace
    span { choice.fetch("name") }
  end

  def choice_status(choice)
    if choice.fetch("id") == round_correct_choice_id(@round.question)
      status_icon "check", "Correct"
    elsif choice.fetch("id") == @attempt.choice_id
      status_icon "x", "Your answer"
    end
  end

  def status_icon(glyph, message)
    span(class: "round-choice-status") do
      icon glyph, size: 18
      plain message
    end
  end
end
