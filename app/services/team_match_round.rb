# frozen_string_literal: true

# TeamMatchRound builds a single round of the team–player matching game.
# It guarantees that the correct team is included in the choices array.
class TeamMatchRound
  def self.choices_for(target, pool:, limit:, mix_sports: false)
    alternatives = pool - [ target ]
    other_sport = alternatives.select { |team| team.league.sport_id != target.league.sport_id }.sample if mix_sports
    distractors = if other_sport
      [ other_sport ] + (alternatives - [ other_sport ]).sample(limit - 1)
    else
      alternatives.sample(limit)
    end
    (distractors + [ target ]).shuffle
  end

  attr_reader :player

  def initialize(player:, pool:)
    @player = player
    @pool   = pool.to_a
    build_choices
  end

  # Returns an array of 4 teams: the correct team plus 3 distractors, shuffled.
  def choices
    @choices
  end

  private

  def build_choices
    @choices = self.class.choices_for(player.team, pool: @pool, limit: 3)
  end
end
