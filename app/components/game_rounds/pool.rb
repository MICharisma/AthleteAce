class GameRounds::Pool < ApplicationComponent
  def initialize(setup, available, season_suggestion)
    @setup, @available, @season_suggestion = setup, available, season_suggestion
  end

  def view_template
    p(class: "round-caption") { "#{pluralize @available, @setup.team_game? ? 'team' : 'player'} available." }
    game_requirements
    coverage if @available.positive? && @setup.seasonal_game?
    availability
    review_rules
  end

  private

  def game_requirements
    if @setup.team_game?
      p(class: "round-caption") { t("roll_call.team_setup.#{@setup.game_type}") }
    elsif @setup.game_type == "on_the_team"
      p(class: "round-caption") { "Pick one team. Questions mix that roster with other players from the same league. Answer yes or no." }
    end
    p(class: "round-caption") { "Choose the original name from up to four options. At least two distinct player names are needed." } if @setup.game_type == "name_ciphers"
  end

  def coverage
    details(class: "round-pool-coverage") do
      summary(class: "round-caption") { "See the player pool by team" }
      ul do
        @setup.pool_coverage.each do |entry|
          li(class: "round-caption") { "#{entry.fetch(:team)&.name || 'Unassigned players'} · #{pluralize(entry.fetch(:count), 'player')}" }
        end
      end
      p(class: "round-caption") { "Recorded players only; some rosters are samples. Multi-team rounds spread picks across these teams as far as the pool allows, without repeating a player." }
    end
  end

  def availability
    if @available.positive? && @available < @setup.length.to_i
      p(class: "round-caption") { "This round will have #{pluralize(@setup.question_count, 'question')}. This pool is smaller than your chosen length, so names won’t repeat to fill it. Choose more teams or another season for more variety." }
    elsif @available.zero?
      p(class: "round-caption") { @season_suggestion ? "Choose a recorded roster season below to use the player lists for these teams." : "Try another season or a broader scope. A playable question needs at least two answer choices." }
    end
  end

  def review_rules
    if @setup.game_type == "phased_repetition"
      p(class: "round-caption") { "Misses return in 10 minutes. Correct answers return after 1, 3, 7, 14, then 30 days. Only due questions in this scope appear." }
    elsif @setup.game_type == "image_recognition"
      p(class: "round-caption") { "Only players with recorded photos are available. At least two distinct player names are needed. No other teams are substituted when this scope has no photos." }
    end
  end
end
