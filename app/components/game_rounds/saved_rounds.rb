class GameRounds::SavedRounds < ApplicationComponent
  include Phlex::Rails::Helpers::TimeAgoInWords

  def initialize(rounds)
    @rounds = rounds
  end

  def view_template
    section(class: "round-panel round-continue", aria: { labelledby: "continue-round-title" }) do
      h2(id: "continue-round-title", class: "profile-section-title") { "Pick up where you left off" }
      @rounds.each do |round|
        div(class: "round-resume-row") do
          div do
            strong { GameRound::GAMES.fetch(round.game_type) }
            p(class: "round-caption") { round.scope_label }
            p(class: "round-caption") { "#{round.stats[:answered]} of #{round.length} answered · #{round.paused? ? 'Paused' : 'Saved'} #{time_ago_in_words(round.updated_at)} ago" }
          end
          link_to "Continue", game_round_path(round), class: "tool-button"
        end
      end
    end
  end
end
