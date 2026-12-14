class DivisionGameSetupService
  MINIMUM_VIABLE_GAME_CHOICES = 2
  GameSetup = Data.define(:team, :choices, :correct_division, :sport)
  attr_reader :difficulty, :num_choices

  def initialize(difficulty:, num_choices: 4)
    @difficulty = difficulty.to_sym
    @num_choices = num_choices
    raise ArgumentError, 'Number of choices must be at least 2' if @num_choices < 2
  end

  def call
    team = select_team_for_game
    return nil unless team

    correct_division = team.division
    
    unless correct_division && team.league && (difficulty != :conference || team.conference)
      Rails.logger.error "Game setup failed: Team #{team.id} (#{team.name}) missing required associations."
      Rails.logger.error "  - Division: #{correct_division&.id}"
      Rails.logger.error "  - Conference: #{team.conference&.id}"
      Rails.logger.error "  - League: #{team.league&.id}"
      return nil
    end

    sport = team.sport
    Rails.logger.info "Setting up game for team #{team.name} in sport #{sport&.name || 'unknown'}"

    choices = generate_choices(team, correct_division)
    
    if choices.nil? || choices.length < MINIMUM_VIABLE_GAME_CHOICES
      Rails.logger.error "Game setup failed: Not enough viable choices generated for team #{team.id} (#{team.name})."
      Rails.logger.error "  - Minimum Required: #{MINIMUM_VIABLE_GAME_CHOICES}, Generated: #{choices&.length || 0}, Requested: #{@num_choices}"
      Rails.logger.error "  - Difficulty: #{difficulty}"
      return nil
    end

    Rails.logger.info "Generated #{choices.length} choices for team #{team.name}:"
    choices.each do |div|
      Rails.logger.info "  - #{div.name} (Conference: #{div.conference&.name}, League: #{div.league.name})"
    end

    GameSetup.new(
      team: team, 
      choices: choices.shuffle, 
      correct_division: correct_division,
      sport: sport
    )
  end

  private

  def select_team_for_game
    teams = Team.joins(:division, :league)
    teams = teams.where.not(divisions: { conference_id: nil }) if difficulty == :conference
    teams.distinct.sample
  end

  def generate_choices(team, correct_division)
    team_league = team.league

    choice_pool_scope = case difficulty
                        when :conference
                          if team.conference && team_league
                            team.conference.divisions.where(league: team_league)
                          else
                            Rails.logger.error "Team #{team.id} is missing conference or league for conference-difficulty game setup."
                            Division.none
                          end
                        when :league
                          team_league&.divisions || Division.none
                        else
                          Rails.logger.warn "Unknown difficulty: #{difficulty}, defaulting to league."
                          team_league&.divisions || Division.none
                        end

    return nil unless choice_pool_scope

    distractor_pool = choice_pool_scope.where.not(id: correct_division.id)
    num_distractors_to_fetch = @num_choices - 1
    distractors = distractor_pool.sample(num_distractors_to_fetch)
    all_choices = ([correct_division] + distractors).uniq
    
    return nil unless correct_division
    final_choices = ([correct_division] + distractors).compact.uniq
    final_choices.any? ? final_choices : nil
  end
end
