require "rails_helper"

RSpec.describe "Games", type: :request do
  let(:league) { create(:league, name: "Coastal Hockey League", sport: create(:sport, name: "Hockey")) }
  let(:season) { create(:season, league: league, year: create(:year, number: 2024)) }
  let(:next_season) { create(:season, league: league, year: create(:year, number: 2025)) }
  let(:herons) { create(:team, league: league, territory: "Oakland", mascot: "Herons") }
  let(:gulls) { create(:team, league: league, territory: "Monterey", mascot: "Gulls") }
  let(:terns) { create(:team, league: league, territory: "Eureka", mascot: "Terns") }
  let(:reyes) { create(:player, team: herons, first_name: "Jordan", last_name: "Reyes") }
  def document = Nokogiri::HTML(response.body)

  def game(name, date, away:, home:, season: self.season)
    Game.create!(name: name, context: league, season: season, begin_date: date).tap do |record|
      { "away" => away, "home" => home }.each do |side, team|
        Contestant.create!(contest: record, campaign: Campaign.find_or_create_by!(team: team, season: season), side: side)
      end
    end
  end

  def appear(player, game, team, **attributes)
    Appearance.create!(player: player, contestant: game.contestants.joins(:campaign).find_by!(campaigns: { team_id: team.id }), **attributes)
  end

  def rows = document.css(".data-table tbody tr").map { it.text.squish }

  it "lists each season with its games and how many have players" do
    opener = game("Opener", "2024-10-01", away: herons, home: gulls)
    game("Second", "2024-10-03", away: gulls, home: terns)
    game("Next year", "2025-10-01", away: gulls, home: terns, season: next_season)
    appear reyes, opener, herons

    get games_path
    expect(document.css(".game-season").map { it.text.squish }).to eq([ "20251 gameNo players recorded", "20242 gamesPlayers in 1" ])
    expect(document.css(".game-season").last["href"]).to eq(games_path(season_id: season.id))
  end

  it "leaves future games out of the recent list" do
    game("Played", Date.yesterday, away: herons, home: gulls)
    game("Scheduled", Date.tomorrow, away: herons, home: gulls)
    get games_path
    expect(rows.size).to eq(1)
    expect(rows.first).to include("Played")
  end

  it "reads a season in date order and narrows it to one team" do
    later = game("Later", "2024-11-01", away: gulls, home: terns)
    opener = game("Opener", "2024-10-01", away: herons, home: gulls)
    game("Next year", "2025-10-01", away: herons, home: gulls, season: next_season)
    appear reyes, opener, herons

    get games_path(season_id: season.id)
    expect(rows.size).to eq(2)
    expect(rows.first).to include("Opener", "Oct 1, 2024", "Oakland Herons at Monterey Gulls", "1")
    expect(rows.last).to include("Later", "None recorded")
    expect(document.at_css(".round-intro").text).to eq("2 games · Players recorded in 1")

    get games_path(season_id: season.id, team_id: terns.id)
    expect(document.css(".data-table tbody a").map { it["href"] }).to eq([ game_path(later) ])
    expect(document.at_css("select[name=team_id] option[selected]").text).to eq("Eureka Terns")
  end

  it "counts each player's games in a season and links to them" do
    first = game("First", "2024-10-01", away: herons, home: gulls)
    second = game("Second", "2024-10-03", away: herons, home: terns)
    game("Third", "2024-10-05", away: herons, home: terns)
    goalie = create(:player, team: gulls, first_name: "Sam", last_name: "Abbott")
    appear goalie, first, gulls
    appear reyes, first, herons
    appear reyes, second, herons

    get games_path(season_id: season.id, view: "players")
    expect(rows.first).to include("Jordan Reyes", "Oakland Herons", "2 games")
    expect(rows.last).to include("Sam Abbott", "Monterey Gulls", "1 game")

    get games_path(season_id: season.id, player_id: reyes.id)
    expect(rows.map { it[/First|Second|Third/] }).to eq(%w[First Second])
    get player_path(reyes)
    expect(document.at_css("a[href='#{games_path(player_id: reyes.id)}']").text).to eq("See 2 recorded appearances")
  end

  it "says when a season or game has no players recorded" do
    scheduled = game("Scheduled", "2024-10-01", away: herons, home: gulls)
    get games_path(season_id: season.id, view: "players")
    expect(document.text).to include("No players are recorded for these games yet.")
    get game_path(scheduled)
    expect(document.at_css(".contest-appearances").text).to include("No players are recorded for this game yet.")
    expect(document.at_css(".back-link")["href"]).to eq(games_path(season_id: season.id))
  end

  it "links a season to its games" do
    get season_path(season)
    expect(document.at_css(".season-games")).to be_nil
    game("Opener", "2024-10-01", away: herons, home: gulls)
    get season_path(season)
    expect(document.css(".season-games a").map { it["href"] }).to eq([ games_path(season_id: season.id), games_path(season_id: season.id, view: "players") ])
  end

  it "orders a race by finish and keeps a shared car's extra result" do
    race = game("Grand Prix", "2024-10-01", away: herons, home: gulls)
    rival = create(:player, team: gulls, first_name: "Sam", last_name: "Abbott")
    appear rival, race, gulls, statistics: { "laps" => 10, "position_text" => "R", "finish_position" => 12, "additional_cars" => [ { "car_number" => "20", "laps" => 4 } ] }
    appear reyes, race, herons, statistics: { "laps" => 70, "position_text" => "1", "finish_position" => 1 }
    get game_path(race)
    expect(document.css(".contest-appearances th").map(&:text)).to eq([ "Player", "Team", "Result", "Laps" ])
    expect(document.css(".contest-appearances tbody tr td:first-child a").map(&:text)).to eq([ "Jordan Reyes", "Sam Abbott" ])
    expect(document.at_css(".contest-appearances").text).to include("Additional cars: Laps 4, Car number 20")
  end

  it "lists a team's starters before its substitutes" do
    opener = game("Opener", "2024-10-01", away: herons, home: gulls)
    substitute = create(:player, team: herons, first_name: "Sam", last_name: "Abbott")
    appear substitute, opener, herons, starter: false
    appear reyes, opener, herons, starter: true
    get game_path(opener)
    expect(rows).to eq([ "Jordan ReyesOakland HeronsYes", "Sam AbbottOakland HeronsNo" ])
  end

  it "returns not found for an unknown season" do
    get games_path(season_id: "missing")
    expect(response).to have_http_status(:not_found)
  end
end
