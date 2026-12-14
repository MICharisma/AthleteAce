class ReviewQueue
  MODELS = { "Player" => Player, "Team" => Team, "Division" => Division, "League" => League, "Sport" => Sport, "City" => City, "Country" => Country }.freeze

  def initialize(ace:, teams: nil, player_id: nil, players: nil, now: Time.current)
    @ace, @teams, @player_id, @players, @now = ace, teams, player_id, players, now
  end

  def entries
    return [] unless @ace

    @entries ||= begin
      scope = @ace.practice_reviews.due(@now)
      if @teams
        team_ids = @teams.pluck(:id)
        scope = scope.where("question ->> 'team_id' IN (:ids) OR jsonb_exists_any(question -> 'team_ids', ARRAY[:ids]::text[])", ids: team_ids)
      end
      scope = scope.where(subject_type: "Player", subject_id: @player_id) if @player_id
      if @players
        scope = scope.where(subject_type: "Player", subject_id: @players.select(:id))
          .or(scope.where(subject_type: "Team", subject_id: @players.select(:team_id)))
      end
      candidates = scope.to_a
      existing = MODELS.transform_values do |model|
        ids = candidates.flat_map do |review|
          ids_for(review, model.name)
        end
        # A player MainCharacter now withholds a name for can't be asked about or offered as a choice.
        scope = model.where(id: ids)
        scope = GameNames.playable(scope) if model == Player
        scope.pluck(:id).to_set
      end
      candidates.select do |review|
        # Team games once asked for a team's sport, league or division; they now give that context as a clue.
        next false if GameRoundSetup::TEAM_GAMES.include?(review.game_type) && !review.question.key?("clues")

        review.question.fetch("choices").size >= 2 &&
          [review.subject_type, review.target_type].uniq.all? do |type|
            ids_for(review, type).all? { existing.fetch(type).include?(it) }
          end
      end
    end
  end

  def questions(length:)
    entries.first(length).map(&:question)
  end

  private

  def ids_for(review, type)
    ids = []
    ids << review.subject_id if review.subject_type == type
    if review.target_type == type
      ids << review.target_id
      ids.concat(review.question.fetch("choices").pluck("id")) unless review.question["answer_policy"] == "boolean"
    end
    ids
  end
end
