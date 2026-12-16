require "rails_helper"
require "tmpdir"

RSpec.describe "Contest venues" do
  let(:league) { create(:league) }
  let(:season) { create(:season, league: league) }
  let(:home_arena) { create(:stadium, name: "Home Arena", entity_code: "STADIUM-HOME_ARENA") }
  let(:helsinki) { create(:stadium, name: "Veikkaus Arena", entity_code: "STADIUM-FI-18-HELSINKI-VEIKKAUS_ARENA") }
  let(:home_team) { create(:team, league: league, stadium: home_arena) }
  let(:away_team) { create(:team, league: league) }
  let(:home_campaign) { Campaign.create!(team: home_team, season: season) }
  let(:away_campaign) { Campaign.create!(team: away_team, season: season) }

  def game_between(stadium: nil, code: nil)
    game = Game.create!(name: "Away at Home", context: league, season: season, stadium: stadium, entity_code: code)
    home = Contestant.create!(contest: game, campaign: home_campaign, side: "home", entity_code: (code && "#{code}-HOME"))
    away = Contestant.create!(contest: game, campaign: away_campaign, side: "away", entity_code: (code && "#{code}-AWAY"))
    [ game, home, away ]
  end

  it "uses a recorded venue, else the home entry's season venue, else the team's" do
    game, = game_between
    expect([ game.venue, game.venue_basis ]).to eq([ home_arena, :home_venue ])
    expect(game.away_from_home_venue?).to be(false)

    season_arena = create(:stadium, name: "Temporary Arena")
    home_campaign.update!(stadium: season_arena)
    expect(game.reload.venue).to eq(season_arena)

    game.update!(stadium: helsinki)
    expect([ game.venue, game.venue_basis ]).to eq([ helsinki, :recorded ])
    expect(game.away_from_home_venue?).to be(true)
    expect(helsinki.hosted_contests).to eq([ game ])
    expect { helsinki.destroy }.not_to change(Stadium, :count)
  end

  it "leaves the venue unknown without a recorded venue or a home side" do
    game = Game.create!(name: "Neutral", context: league, season: season)
    Contestant.create!(contest: game, campaign: home_campaign)
    expect([ game.venue, game.venue_basis ]).to eq([ nil, nil ])
  end

  it "allows one home and one away entry per game, and sides only on games" do
    game, = game_between
    third = create(:team, league: league)
    extra = Contestant.new(contest: game, campaign: Campaign.create!(team: third, season: season), side: "home")
    expect(extra).not_to be_valid
    expect(Contestant.new(contest: game, campaign: extra.campaign, side: "visitor")).not_to be_valid
    cup = Contest.create!(name: "Cup", kind: "cup", context: league, season: season)
    expect(Contestant.new(contest: cup, campaign: home_campaign, side: "home")).not_to be_valid
  end

  it "fills missing venues and sides from manifests via LibraryImporter, then reports differences without overwriting" do
    league.update!(entity_code: "HCK-LEAGUE-NHL")
    season.update!(entity_code: "HCK-NHL-SEASON_2026_2027")
    home_team.update!(entity_code: "HCK-NHL-TEAM-HOME")
    away_team.update!(entity_code: "HCK-NHL-TEAM-AWAY")
    home_campaign.update!(entity_code: "HCK-NHL-SEASON_2026_2027-TEAM-HOME")
    away_campaign.update!(entity_code: "HCK-NHL-SEASON_2026_2027-TEAM-AWAY")
    game, home, away = game_between(code: "HCK-NHL-GAME_1")
    home.update!(side: nil)
    away.update!(side: nil)
    helsinki
    manifest = {
      format: "micharisma-seeds/v1",
      namespace: "MIC",
      catalog: "ALA",
      records: [
        { type: "League", code: league.entity_code },
        { type: "Game", code: "HCK-NHL-GAME_1",
          references: { context: league.entity_code, season: season.entity_code, stadium: helsinki.entity_code } },
        { type: "Contestant", code: home.entity_code, attributes: { side: "home" },
          references: { contest: game.entity_code, campaign: home_campaign.entity_code } },
        { type: "Contestant", code: away.entity_code, attributes: { side: "away" },
          references: { contest: game.entity_code, campaign: away_campaign.entity_code } }
      ]
    }
    Dir.mktmpdir do |directory|
      path = File.join(directory, "nhl.json")
      File.write(path, JSON.generate(manifest))
      first = Seeds::LibraryImporter.new.call([ path ])
      expect([ first[:updated].size, first[:conflicts].size ]).to eq([ 3, 0 ])
      expect([ game.reload.stadium, home.reload.side, away.reload.side ]).to eq([ helsinki, "home", "away" ])

      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:updated].size, replay[:unchanged].size, replay[:conflicts].size ]).to eq([ 0, 4, 0 ])

      game.update!(stadium: home_arena)
      conflict = Seeds::LibraryImporter.new.call([ path ])
      expect(conflict[:conflicts].sole[:differences]).to eq("stadium" => { existing: home_arena.id, incoming: helsinki.id })
      expect(game.reload.stadium).to eq(home_arena)
    end
  end
end
