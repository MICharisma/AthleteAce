# Which team fits a context: its sport, its league, or its division. The
# context is a Roll Call clue; wrong answers come from the team's peers, so a
# division question offers other teams in the same league. Teams that share a
# name, like a college's men's and women's programs, are one answer.
class TeamContextRound
  attr_reader :teams

  def initialize(mode:, teams:, pool:)
    @mode = mode
    subject_ids = teams.map(&:id).to_set
    groups = (pool + teams).uniq(&:id).group_by { Team.normalized_name(it.name) }.values
    @groups = groups.to_h { |group| [ (group.find { subject_ids.include?(it.id) } || group.first).id, group ] }
    entities = @groups.map do |id, group|
      RollCall::Entity.new(id, group.first.name, group.filter_map { context(it) }.to_h)
    end
    asked = @groups.filter_map { |id, group| id if group.any? { subject_ids.include?(it.id) } }
    @quiz = RollCall::NameQuiz.new(type: "Team", entities: entities, mode: mode, subject_ids: asked, clue_count: 1,
      peers: ->(entity) { @groups.fetch(entity.id).map { peer(it) } })
    @teams = @quiz.subjects.map { team_for(it.id) }
  end

  delegate :available_count, to: :@quiz

  def questions(length:)
    @quiz.questions(length: length) { it.clues.keys.first }.map do |question|
      question.merge(team_id: question.fetch(:subject_id), choices: question.fetch(:choices).map { choice(it) })
    end
  end

  private

  def context(team)
    case @mode
    when "guess_the_sport" then [ "sport/#{team.league.sport_id}", team.league.sport.name ]
    when "guess_the_league" then [ "league/#{team.league_id}", team.league.name ]
    when "guess_the_division"
      [ "division/#{team.division.id}", "#{team.league.short_name} · #{team.division.name}" ] if team.division
    end
  end

  def peer(team)
    case @mode
    when "guess_the_league" then team.league.sport_id
    when "guess_the_division" then team.league_id
    end
  end

  def team_for(id)
    @groups.fetch(id).find { it.id == id }
  end

  def choice(item)
    team = team_for(item.fetch(:id))
    item.merge(abbreviation: team.abbreviation, territory: team.territory, mascot: team.mascot,
      primary_color: team.primary_color, secondary_color: team.secondary_color, text_color: team.text_color)
  end
end
