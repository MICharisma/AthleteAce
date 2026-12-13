class PlayerNameRound
  attr_reader :players
  delegate :available_count, to: :@quiz

  def initialize(mode:, players:, season:, subject_ids:, season_pool:)
    @season, @season_pool = season, season_pool
    @by_id = players.index_by(&:id)
    entities = players.map do |player|
      clues = mode == "connections" ? associations(player) : {}
      RollCall::Entity.new(player.id, player.display_name, clues)
    end
    @quiz = RollCall::NameQuiz.new(type: "Player", entities: entities, mode: mode, subject_ids: subject_ids)
    @players = @quiz.subjects.map { @by_id.fetch(it.id) }
  end

  def questions(length:, balance_teams: false)
    group = ->(entity) { teams(@by_id.fetch(entity.id)).first&.id } if balance_teams
    @quiz.questions(length: length, &group).map do |question|
      roster = teams(@by_id.fetch(question.fetch(:subject_id)))
      team = roster.first if roster.one?
      question.merge(team_id: team&.id, team_name: team&.name, team_ids: roster.map(&:id),
        season_id: @season&.id, season_name: @season&.name).compact
    end
  end

  private

  def teams(player)
    @season ? @season_pool.teams_for(player) : [player.team].compact
  end

  def associations(player)
    clues = teams(player).to_h do |team|
      ["team/#{team.id}", I18n.t("roll_call.roster", team: [team.name, @season&.name].compact.join(" · "))]
    end
    if player.birthdate
      clues["birth_year/#{player.birthdate.year}"] = I18n.t("roll_call.born", year: player.birthdate.year)
    end
    unless @season
      player.jersey_number_assignments.each do |assignment|
        next unless assignment.team_id == player.team_id && assignment.covers?(Date.current, Date.current)

        clues["jersey/#{assignment.id}"] = I18n.t("roll_call.jersey", number: assignment.number)
      end
    end
    if (city = player.birth_city)
      clues["birth_city/#{city.id}"] = I18n.t("roll_call.city", city: city.name)
    end
    if (country = player.birth_country)
      clues["birth_country/#{country.id}"] = I18n.t("roll_call.country", country: country.name)
    end
    clues
  end
end
