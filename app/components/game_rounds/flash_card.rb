# frozen_string_literal: true

class GameRounds::FlashCard < ApplicationComponent
  register_output_helper :round_player_portrait
  register_output_helper :round_team_badge
  register_value_helper :team_name_ambiguous?
  register_value_helper :team_context_label

  def initialize(card, season:, hidden:, step:)
    @player, @team, @position = card.values_at(:player, :team, :position)
    @season = season
    @hidden = hidden
    @step = step
  end

  def view_template
    section(class: "round-subject flash-card", hidden: @hidden, data: { flash_cards_target: "card", step: @step }) do
      round_player_portrait palette, @player
      div(class: "round-subject-details") do
        p(class: "eyebrow") { "Listed for #{@season.name}" } if @season
        p(class: "flash-card-sentence") do
          player_name
          whitespace
          team_phrase
          whitespace
          span(class: "flash-card-position") { "(#{@position})" } if @position
        end
      end
    end
  end

  private

  def palette
    {
      "subject_primary_color" => @team.primary_color,
      "subject_secondary_color" => @team.secondary_color,
      "subject_text_color" => @team.text_color
    }
  end

  def player_name
    link_to player_path(@player), class: "flash-card-player" do
      if @player.first_name.present? && @player.last_name.present?
        span(class: "flash-card-given") { @player.first_name }
        whitespace
        span(class: "flash-card-family") { @player.last_name }
      else
        span(class: "flash-card-given") { @player.display_name }
      end
    end
  end

  def team_phrase
    span(class: "flash-card-team-phrase") do
      plain(@team.territory.present? ? "is on the" : "is on")
      whitespace
      span(class: "flash-card-team") do
        round_team_badge @team
        strong { @team.name }
      end
      if team_name_ambiguous?(@team) && (context_label = team_context_label(@team, style: :short)).present?
        span(class: "round-caption") { "(#{context_label})" }
      end
    end
  end
end
