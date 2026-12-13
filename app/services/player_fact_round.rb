class PlayerFactRound
  attr_reader :players

  def initialize(players:, game_type:, fact_type:, season: nil, team_for: nil, subject_ids: nil, team_choices: nil, mix_sports: false)
    @season, @team_for = season, team_for
    @game_type = game_type
    @fact_type = fact_type
    @mix_sports = mix_sports
    @players = players.select { |player| target_for(player) && (game_type != "image_recognition" || player.photo_url(recognition: true).present?) }
    @players = @players.uniq { |player| player.display_name.squish.downcase } if game_type == "image_recognition"
    @targets = team_choices || @players.map { |player| target_for(player) }.uniq(&:id)
    @players = @players.select { |player| subject_ids.include?(player.id) } if subject_ids
  end

  def available_count
    @targets.size >= 2 ? players.size : 0
  end

  def questions(length:, balance_teams: false)
    key = balance_teams ? ->(player) { team_for(player)&.id } : nil
    RollCall::SubjectPicker.pick(players, length: length, &key).map do |player|
      target = target_for(player)
      choices = TeamMatchRound.choices_for(target, pool: @targets, limit: 3, mix_sports: @mix_sports)
      duplicate_names = @fact_type == "team" ? Team.ambiguous_names(choices) : Set.new
      { subject_type: "Player", subject_id: player.id, subject_name: player.display_name,
        target_type: target.class.name, target_id: target.id, target_name: name_of(target),
        game_type: @game_type, fact_type: @fact_type, team_id: team_for(player)&.id, team_name: team_for(player)&.name,
        season_id: @season&.id, season_name: @season&.name,
        subject_photo_url: player.photo_url(recognition: @game_type == "image_recognition"),
        choices: choices.map { |choice|
          { id: choice.id, name: name_of(choice) }.tap do |entry|
            if @fact_type == "team" && choice.is_a?(Team) && duplicate_names.include?(Team.normalized_name(choice.name)) &&
              (context = choice.league_sport_label(style: :short)).present?
              entry[:league_context] = context
            end
          end
        } }
    end
  end

  private

  # Players go by the name MainCharacter authorizes; teams, cities and countries by their own.
  def name_of(record)
    record.respond_to?(:display_name) ? record.display_name : record.name
  end

  def team_for(player)
    @team_for ? @team_for.call(player) : player.team
  end

  def target_for(player)
    return player if @game_type == "image_recognition"

    return team_for(player) if @fact_type == "team"

    player.public_send(GameRoundSetup::FACTS.fetch(@fact_type).last)
  end
end
