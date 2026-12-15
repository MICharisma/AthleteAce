require "rails_helper"
require "tmpdir"

RSpec.describe "WNBA seasons", :seed_library do
  TRADED = {
    "2016" => { player: "BKT-WNBA-PLAYER-HARDING_LINDSEY", clubs: %w[NYL PHX] },
    "2017" => { player: "BKT-WNBA-PLAYER-BURDICK_CIERRA", clubs: %w[NYL SAS], team_abbreviations: %w[NYL LVA] },
    "2018" => { player: "BKT-WNBA-PLAYER-BENTLEY_ALEX", clubs: %w[ATL CON] },
    "2019" => { player: "BKT-WNBA-PLAYER-PLAISANCE_THERESA", clubs: %w[CON DAL] },
    "2020" => { player: "BKT-WNBA-PLAYER-MAVUNGA_STEPHANIE", clubs: %w[CHI IND] },
    "2021" => { player: "BKT-WNBA-PLAYER-CANNON_EMMA", clubs: %w[CON IND LVA] },
    "2022" => { player: "BKT-WNBA-PLAYER-SIMS_ODYSSEY", clubs: %w[CON MIN] },
    "2023" => { player: "BKT-WNBA-PLAYER-DIXON_LIZ", clubs: %w[CON PHX] },
    "2024" => { player: "BKT-WNBA-PLAYER-BANHAM_RACHEL", clubs: %w[CHI CON] },
    "2025" => { player: "BKT-WNBA-PLAYER-KONE_SIKA", clubs: %w[ATL WAS] },
    "2026" => { player: "BKT-WNBA-PLAYER-WILLIAMS_KIANA", clubs: %w[LAS PHX TOR] }
  }.freeze

  before(:context) do
    @rows_by_season = TRADED.keys.to_h { |season| [ season, Seeds::BatchClosure.new.rows("wnba/#{season}") ] }
  end

  def import(season)
    Dir.mktmpdir do |directory|
      path = File.join(directory, "wnba.json")
      Seeds::BatchClosure.write(@rows_by_season.fetch(season), path)
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end
  end

  def player(code) = Player.find_by!(entity_code: code)
  def campaign(season, club) = Campaign.find_by!(entity_code: "BKT-WNBA-SEASON_#{season}-TEAM-#{club}")

  it "seeds the league apart from the NBA, with its 2026 season and conferences" do
    import("2026")
    league = League.find_by!(entity_code: "BKT-LEAGUE-WNBA")
    season = Season.find_by!(entity_code: "BKT-WNBA-SEASON_2026")
    expect([ season.league, season.start_date.iso8601, season.end_date.iso8601 ]).to eq([ league, "2026-05-08", "2026-09-24" ])
    expect(Campaign.where(season: season).count).to eq(15)
    expect(campaign("2026", "TOR").conference.name).to eq("Eastern Conference")
  end

  it "gives every club its season appearance union, with each club a traded player played for" do
    import("2026")
    rosters = Roster.joins(:campaign).where(campaigns: { season_id: campaign("2026", "TOR").season_id })
    expect(rosters.map { [ it.kind, it.coverage ] }.uniq).to eq([ %w[season_appearance_union complete] ])
    williams = player(TRADED.fetch("2026").fetch(:player))
    expect(williams.campaigns.map { it.team.abbreviation }).to contain_exactly(*TRADED.fetch("2026").fetch(:clubs))
  end

  it "counts the Commissioner's Cup final apart from the regular season" do
    import("2026")
    stewart = campaign("2026", "NYL").roster_entries.find_by!(player: player("BKT-WNBA-PLAYER-STEWART_BREANNA"))
    expect(stewart.details.slice("regular_season_games", "commissioners_cup_final_games", "playoff_games"))
      .to eq("regular_season_games" => 42, "commissioners_cup_final_games" => 1, "playoff_games" => 5)
  end

  it "homes each club at the arena of most of its home games" do
    import("2026")
    tempo = Team.find_by!(entity_code: "BKT-WNBA-TEAM-TOR")
    expect([ tempo.stadium.name, campaign("2026", "TOR").city.name ]).to eq([ "Coca-Cola Coliseum", "Toronto" ])
    expect(tempo.tenancies.map { [ it.role, it.start_date.iso8601 ] }).to eq([ %w[home 2026-05-08] ])
    expect(Team.find_by!(entity_code: "BKT-WNBA-TEAM-CON").stadium.city.state.name).to eq("Connecticut")
  end

  it "keeps San Antonio Stars campaigns on the Las Vegas Aces Team" do
    import("2016")
    stars = campaign("2016", "SAS")
    expect([ stars.display_name, stars.abbreviation, stars.team.entity_code ]).to eq(
      [ "San Antonio Stars", "SAS", "BKT-WNBA-TEAM-LVA" ])
    expect(stars.stadium.city.name).to eq("San Antonio")
  end

  it "adds the Golden State Valkyries expansion in 2025" do
    import("2025")
    season = Season.find_by!(entity_code: "BKT-WNBA-SEASON_2025")
    expect(Campaign.where(season: season).count).to eq(13)
    valkyries = campaign("2025", "GSV")
    expect([ valkyries.display_name, valkyries.team.entity_code ]).to eq([ "Golden State Valkyries", "BKT-WNBA-TEAM-GSV" ])
  end

  TRADED.each do |season, example|
    next if season == "2026"

    it "lists every club for a #{season} trade" do
      import(season)
      traded = player(example.fetch(:player))
      season_record = Season.find_by!(entity_code: "BKT-WNBA-SEASON_#{season}")
      campaigns = traded.campaigns.where(season: season_record)
      expect(campaigns.map(&:abbreviation)).to contain_exactly(*example.fetch(:clubs))
      if example[:team_abbreviations]
        expect(campaigns.map { it.team.abbreviation }).to contain_exactly(*example.fetch(:team_abbreviations))
      end
    end
  end
end
