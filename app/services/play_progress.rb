# Read learning progress from saved attempts; correcting a miss clears it immediately.
class PlayProgress
  attr_reader :ace, :now, :time_zone

  def initialize(ace:, players: nil, now: Time.current)
    @ace = ace
    @players = players
    @now = now
    @time_zone = ace.play_time_zone
  end

  def streaks
    @streaks ||= begin
      zone = GameAttempt.connection.quote(time_zone.tzinfo.identifier)
      date = Arel.sql("DATE(created_at AT TIME ZONE 'UTC' AT TIME ZONE #{zone})")
      days = attempts.distinct.order(date).pluck(date)
      run = best = 0
      previous = nil
      days.each do |day|
        run = previous == day - 1 ? run + 1 : 1
        best = [ best, run ].max
        previous = day
      end
      today = now.in_time_zone(time_zone).to_date
      { current: days.last && days.last >= today - 1 ? run : 0, best: best }
    end
  end

  def names_known
    known_player_ids.size
  end

  def known_player_ids
    @known_player_ids ||= RollCall::Recall.known_ids(player_attempts.where(target_entity_type: "Player"))
  end

  def correct_player_ids
    memories.select { |memory| memory[:correct].positive? }.map { |memory| memory[:player_id] }
  end

  def missed_player_ids
    memories.select { |memory| !memory[:latest_correct] }.map { |memory| memory[:player_id] }
  end

  def player_status(player_id)
    @player_statuses ||= memories.to_h do |memory|
      status = if !memory[:latest_correct]
        :missed
      elsif known_player_ids.include?(memory[:player_id])
        :known
      else
        :correct
      end
      [ memory[:player_id], status ]
    end
    @player_statuses.fetch(player_id, :unpracticed)
  end

  def misses(limit: 3)
    ordered = RollCall::Recall.for(player_attempts, by_context: true)
      .select { it[:misses].positive? }.map { it.merge(player_id: it[:subject_id]) }
      .sort_by { |memory| [ -memory[:misses], -memory[:last_seen].to_f, memory[:player_id] ] }
      .uniq { it[:player_id] }
    ids = ordered.map { |memory| memory[:player_id] }
    players = Player.where(id: ids).includes(team: :league, figure: :main_character_names).index_by(&:id)
    latest = attempts.where(id: ordered.map { |memory| memory[:attempt_id] }).includes(:game_round).index_by(&:subject_entity_id)
    recorded = latest.transform_values do |attempt|
      attempt.game_round&.questions&.[](attempt.round_position)
    end
    recorded_teams = Team.where(id: recorded.values.compact.map { |question| question["team_id"] || (question["target_id"] if question["target_type"] == "Team") }).index_by(&:id)
    playable = GameRoundSetup.new(include_inactive: true).subjects.where(id: ids).pluck(:id)
    ordered.filter_map do |memory|
      player = players[memory[:player_id]]
      next if player.nil? || player.name_withheld?

      question = recorded[player.id]
      team = question ? recorded_teams[question["team_id"] || (question["target_id"] if question["target_type"] == "Team")] : player.team
      next unless question || (team && playable.include?(player.id))
      question = question.merge("game_type" => question.fetch("game_type", latest[player.id].game_type)) if question

      memory.merge(player: player, team: team, question: question, season_name: question&.dig("season_name"))
    end.first(limit)
  end

  def players_today
    since = now.in_time_zone(time_zone).beginning_of_day
    ids = attempts.where(subject_entity_type: "Player", created_at: since..now).select(:subject_entity_id)
    Player.where(id: ids).includes(:team, figure: :main_character_names).by_name.limit(4)
  end

  private

  def attempts
    scope = ace.game_attempts.where(game_type: GameRound::GAMES.keys, created_at: ..now)
    scope = scope.where(subject_entity_type: "Player", subject_entity_id: @players.select(:id)) if @players
    scope
  end

  def player_attempts
    attempts.where(subject_entity_type: "Player", subject_entity_id: Player.select(:id))
  end

  def memories
    @memories ||= RollCall::Recall.for(player_attempts).map { |row| row.merge(player_id: row[:subject_id]) }
  end
end
