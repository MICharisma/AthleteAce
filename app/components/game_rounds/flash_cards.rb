# frozen_string_literal: true

class GameRounds::FlashCards < ApplicationComponent
  def initialize(setup, cards)
    @setup = setup
    @cards = cards
  end

  def view_template
    data = { controller: "flash-cards", flash_cards_delay_value: @setup.delay, action: "keydown@window->flash-cards#key" }
    div(class: "round-page flash-card-page", data: data) { yield }
  end

  def scoreboard
    render GameRounds::GameBar.new("Flash Cards", @setup.scope_label) do
      strong(data: { flash_cards_target: "counter" }) { "1 / #{@cards.size}" }
      whitespace
      span(class: "round-caption", data: { flash_cards_target: "pace" }) { @setup.delay.zero? ? "At your pace" : "#{@setup.delay}s per card" }
    end
    progress(value: 1, max: @cards.size, aria: { label: "Cards seen" }, class: "round-progress", data: { flash_cards_target: "progress" })
  end

  def deck
    div(class: "flash-card-deck", aria: { live: "polite" }) do
      @cards.each_with_index do |card, index|
        render GameRounds::FlashCard.new(card, season: @setup.season, hidden: index.positive?, step: @setup.delay.zero? ? 4 : 1)
      end
      finish
    end
  end

  def controls
    footer(class: "round-play-footer flash-card-controls") do
      button(type: "button", class: "tool-button", disabled: true, data: { flash_cards_target: "previous", action: "flash-cards#previous" }) { "Previous" }
      button(type: "button", class: "tool-button", hidden: @setup.delay.zero?, aria: { pressed: "false" }, data: { flash_cards_target: "pause", action: "flash-cards#toggle" }) { "Pause" }
      button(type: "button", class: "game-button", data: { flash_cards_target: "next", action: "flash-cards#next" }) do
        plain "Next"
        icon "arrow-right", size: 18
      end
      pace_buttons
      link_to "Change setup", new_game_round_path(@setup.scope_params), class: "tool-link", data: { flash_cards_target: "paceLink" }
      whitespace
      span(class: "round-caption") { "← → to flip · Space to pause" }
    end
  end

  private

  def pace_buttons
    div(class: "flash-card-delays", role: "group", aria: { label: "Advance" }) do
      GameRoundSetup::DELAYS.each do |delay|
        button(type: "button", class: "flash-card-delay",
          aria: { pressed: (@setup.delay == delay).to_s, label: delay.zero? ? "Advance at your pace" : "Advance every #{delay} seconds" },
          data: { delay: delay, flash_cards_target: "delay", action: "flash-cards#changeDelay" }) { delay.zero? ? "Tap" : "#{delay}s" }
      end
    end
  end

  def finish
    section(class: "round-panel flash-card-finish", hidden: true, data: { flash_cards_target: "finish" }) do
      icon "check", size: 36
      h1(class: "page-title") { "That’s the deck." }
      p { "#{pluralize @cards.size, 'player'} and their teams. Shuffle for a fresh draw or test yourself on these names." }
      div(class: "flash-card-finish-actions") do
        link_to "Shuffle again", flash_cards_path(@setup.scope_params.except("game_type")), class: "game-button", data: { flash_cards_target: "paceLink" }
        link_to "Quiz me on these", new_game_round_path(quiz_params), class: "tool-button"
      end
    end
  end

  def quiz_params
    @setup.scope_params.except("game_type", "delay", "practice_filter").merge(
      "game_type" => "player_team_match", "player_ids" => @cards.map { |card| card.fetch(:player).id }
    )
  end
end
