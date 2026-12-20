# frozen_string_literal: true

class Play::Preview < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith
  include Phlex::Rails::Helpers::TurboFrameTag

  register_output_helper :button_tag
  register_value_helper :google_sign_in_button

  def view_template
    div(class: "round-page") { yield }
  end

  def introduction
    render PageHeading.new("Know every name", eyebrow: "Play · preview") do
      p(class: "round-intro") { "Ten-name rounds that turn the players you watch into names you know, with spaced review for the ones you miss." }
    end
  end

  def team_match(preview)
    question = preview.fetch("question")
    render RoundPanel.new("Try one · Team Match") do
      prompt question.fetch("subject_name"), question["season_name"]
      if preview.key?("correct")
        result preview.fetch("correct"), question.fetch("target_name")
      else
        choices preview.fetch("token"), question.fetch("choices")
      end
    end
  end

  def unavailable
    render RoundPanel.new("No preview question available") do
      p { "This scope needs recorded players and at least two teams. Explore Browse or choose another scope." }
      link_to "Browse", browse_path, class: "tool-button", data: { turbo_frame: "_top" }
    end
  end

  def ways_to_play
    render RoundPanel.new("Ways to play") do
      ul { GameRound::GAMES.each_value { |name| li { name } } }
    end
  end

  def sign_in
    div(class: "round-summary-actions") do
      link_to "Sign in to play", new_ace_session_path, class: "game-button"
      if (google = google_sign_in_button)
        raw google
      else
        link_to "New here? Create a free account", new_ace_registration_path, class: "tool-button"
      end
    end
  end

  private

  def prompt(player, season)
    p(class: "round-caption") { season }
    h3(class: "page-title") { player }
    p { "Which team is this player #{season ? "listed with for #{season}" : "on"}?" }
  end

  def result(correct, team)
    p(role: "status", class: "profile-section-title") { "#{correct ? "Correct" : "Not quite"}. #{team}" }
    p { "Sign in to start saved rounds and track your streak." }
  end

  def choices(token, teams)
    form_with url: play_preview_path do |form|
      form.hidden_field :token, value: token
      div(class: "round-choices") do
        teams.each do |choice|
          button_tag choice.fetch("name"), type: "submit", name: "choice_id", value: choice.fetch("id"), class: "round-choice"
        end
      end
      button_tag "I don't know", type: "submit", name: "choice_id", value: "", class: "tool-button"
    end
  end
end
