class Play::PracticeQueue < ApplicationComponent
  register_output_helper :entity_avatar

  def initialize(misses:, due:, players:)
    @misses, @due, @players = misses, due, players
  end

  def view_template
    return if @misses.empty? && @due.zero? && @players.empty?

    div(class: "play-home-grid") do
      missed_players if @misses.any?
      due_reviews if @due.positive?
      players_today if @players.any?
    end
  end

  private

  def missed_players
    section(class: "play-panel play-misses", aria: { labelledby: "play-misses-title" }) do
      div(class: "play-section-heading") do
        h2(id: "play-misses-title") { "You keep missing" }
        link_to "History", strength_game_attempts_path, class: "tool-link"
      end
      p(class: "round-caption") { "All player games · unresolved misses" }
      ul(class: "play-player-list") do
        @misses.each { |miss| missed_player miss }
      end
      button_to "Drill these #{@misses.size}", play_drill_misses_path, class: "game-button"
      p(class: "round-caption") { "A correct answer clears a name from this list." }
    end
  end

  def missed_player(miss)
    player = miss.fetch(:player)
    li do
      entity_avatar player
      div do
        link_to player.display_name, player_path(player), class: "play-quest-name"
        p { [ miss[:team]&.name || "Recorded question", miss[:season_name].presence, player.current_position.presence ].compact.join(" · ") }
        span(class: "play-miss-count") { "Missed #{miss[:misses]}×" }
      end
    end
  end

  def due_reviews
    section(class: "play-panel", aria: { labelledby: "play-review-title" }) do
      h2(id: "play-review-title", class: "profile-section-title") { "Due for review" }
      p { "#{pluralize(@due, "question")} ready to revisit." }
      button_to "Review now", game_rounds_path, params: { game_type: "phased_repetition", include_inactive: true }, class: "game-button"
      p(class: "round-caption") { "A miss returns in 10 minutes. Correct answers gradually space reviews farther apart." }
    end
  end

  def players_today
    section(class: "play-panel play-rate-today", aria: { labelledby: "play-rate-title" }) do
      div(class: "play-section-heading") do
        h2(id: "play-rate-title") { "Rate who you met" }
        span(class: "eyebrow") { "Today’s practice" }
      end
      ul(class: "play-player-list") do
        @players.each do |player|
          li do
            entity_avatar player
            div do
              h3 { player.display_name }
              p { player.team&.name }
            end
            link_to "Rate", player_path(player, anchor: "player-ratings-title"), class: "tool-button", aria: { label: "Rate #{player.display_name}" }
          end
        end
      end
    end
  end
end
