class GameCatalog
  attr_reader :season, :team, :player

  def initialize(season_id: nil, team_id: nil, player_id: nil)
    @season = Season.find(season_id.to_s) if season_id.present?
    @team = Team.find(team_id.to_s) if team_id.present?
    @player = Player.find(player_id.to_s) if player_id.present?
  end

  def filtered?
    [ season, team, player ].any?
  end

  # A season reads from its opening game. Lists that span seasons start with the newest.
  def games
    games = Game.where(id: entries.select(:contest_id)).includes(:stadium, contestants: { campaign: [ :team, :season ] })
    season ? games.order(:begin_date, :id) : games.merge(newest_first)
  end

  def recent_games
    Game.where(begin_date: [ nil, ..Date.current ]).includes(:stadium, contestants: { campaign: [ :team, :season ] }).merge(newest_first).limit(10)
  end

  def players
    played = appearances.group(:player_id).select("appearances.player_id, COUNT(DISTINCT contestants.contest_id) AS games_count")
    Player.joins("INNER JOIN (#{played.to_sql}) played ON played.player_id = players.id")
      .select("players.*, played.games_count").order("played.games_count DESC").by_name.includes(:figure)
  end

  def campaigns_for(players)
    pairs = appearances.where(player_id: players.map(&:id)).distinct.pluck(:player_id, "contestants.campaign_id")
    campaigns = Campaign.where(id: pairs.map(&:last)).includes(:team, :season).index_by(&:id)
    pairs.group_by(&:first).transform_values { |rows| rows.map { |_, id| campaigns.fetch(id) }.sort_by(&:name) }
  end

  def player_counts(games)
    Appearance.joins(:contestant).where(contestants: { contest_id: games.map(&:id) }).group("contestants.contest_id").distinct.count(:player_id)
  end

  def recorded_games_count
    appearances.distinct.count("contestants.contest_id")
  end

  def seasons
    Season.where(id: game_counts.keys).newest_first.includes(:year, :league).group_by(&:league).sort_by { |league, _| league.name }
  end

  def game_counts
    @game_counts ||= season_entries.group("campaigns.season_id").distinct.count(:contest_id)
  end

  def recorded_counts
    @recorded_counts ||= season_entries.joins(:appearances).group("campaigns.season_id").distinct.count(:contest_id)
  end

  def teams
    return [] unless season

    (Team.where(id: season_entries.where(campaigns: { season_id: season.id }).select("campaigns.team_id")).to_a | [ team ].compact).sort_by(&:name)
  end

  private

  def newest_first
    Game.order(Arel.sql("contests.begin_date DESC NULLS LAST, contests.id DESC"))
  end

  def season_entries
    Contestant.joins(:campaign, :contest).where(contests: { type: "Game" })
  end

  def entries
    entries = Contestant.joins(:campaign)
    entries = entries.where(campaigns: { season_id: season.id }) if season
    entries = entries.where(campaigns: { team_id: team.id }) if team
    entries = entries.where(id: Appearance.where(player_id: player.id).select(:contestant_id)) if player
    entries
  end

  def appearances
    Appearance.joins(:contestant).where(contestant_id: entries.select(:id))
  end
end
