require "rails_helper"
require "tmpdir"

RSpec.describe "Formula One seeds", :seed_library do
  before(:context) do
    # The season batches plus the catalog records they reference.
    # The full history is replayed by db:seed; these seasons cover each kind of reviewed decision.
    @rows = Seeds::BatchClosure.new.rows("f1/1954", "f1/1958", "f1/1963", "f1/1980", "f1/2006", "f1/2009", "f1/2025", "f1/2026")
  end

  def import
    Dir.mktmpdir do |directory|
      path = File.join(directory, "f1.json")
      Seeds::BatchClosure.write(@rows, path)
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end
  end

  it "imports one motorsport league with its constructors, drivers, circuits, every session and the titles" do
    import
    league = League.find_by!(entity_code: "MOT-LEAGUE-F1")
    expect([ league.sport.name, league.jurisdiction.abbreviation ]).to eq([ "Motorsport", "FIA" ])
    season = Season.find_by!(entity_code: "MOT-F1-SEASON_2026")
    expect([ season.campaigns.count, season.end_date.iso8601 ]).to eq([ 11, "2026-12-06" ])
    expect(Game.where(season: season).count).to eq(29)
    expect(Game.where(context: league).where(stadium_id: nil)).to be_empty
    championship = Contest.find_by!(entity_code: "MOT-F1-SEASON_2026-CHAMPIONSHIP")
    expect(championship.games.count).to eq(29)
    expect(championship.title_awards.map { [ it.key, it.recipient.entity_code ] }).to contain_exactly(
      [ "f1_drivers_championship", "MOT-F1-PLAYER-ANTONELLI_ANDREA_KIMI" ], [ "f1_constructors_championship", "MOT-F1-TEAM-MERCEDES" ])
    expect(championship.contestants.find_by!(placing: 1).campaign.team.entity_code).to eq("MOT-F1-TEAM-MERCEDES")

    relocated = Game.find_by!(entity_code: "MOT-F1-SEASON_2026-ROUND_16-RACE")
    expect([ relocated.name, relocated.venue.name, relocated.venue.country.name ]).to eq([ "Bahrain Grand Prix in Malaysia", "Sepang International Circuit", "Malaysia" ])
  end

  it "keeps car numbers to observed runs, so a mid-season swap splits them" do
    import
    lawson = Player.find_by!(entity_code: "MOT-F1-PLAYER-LAWSON_LIAM")
    runs = lawson.jersey_number_assignments.where(start_date: Date.new(2026)..).order(:start_date).map { [ it.team.entity_code, it.start_date.iso8601, it.end_date.iso8601 ] }
    expect(runs).to eq([
      [ "MOT-F1-TEAM-RB", "2026-03-08", "2026-07-26" ],
      [ "MOT-F1-TEAM-RED_BULL", "2026-08-22", "2026-09-13" ],
      [ "MOT-F1-TEAM-RB", "2026-09-26", "2026-12-06" ]
    ])
  end

  it "continues a renamed constructor as one Team with each season's name" do
    import
    audi = Team.find_by!(entity_code: "MOT-F1-TEAM-AUDI")
    expect(audi.campaigns.joins(:season).order("seasons.label").map { [ it.season.label, it.display_name ] }).to eq([ %w[2006 BMW\ Sauber], %w[2009 BMW\ Sauber], %w[2025 Sauber], %w[2026 Audi] ])
    expect(Player.find_by!(entity_code: "MOT-F1-PLAYER-HULKENBERG_NICO").campaigns.map(&:team).uniq).to eq([ audi ])
  end

  it "follows a team through its names, and keeps a reused constructor ID's eras apart" do
    import
    mercedes = Team.find_by!(entity_code: "MOT-F1-TEAM-MERCEDES")
    expect(mercedes.campaigns.joins(:season).order("seasons.label").map { [ it.season.label, it.display_name ] })
      .to eq([ %w[2006 Honda], %w[2009 Brawn], %w[2025 Mercedes], %w[2026 Mercedes] ])
    brawn_title = Contest.find_by!(entity_code: "MOT-F1-SEASON_2009-CHAMPIONSHIP").title_awards.find_by!(key: "f1_constructors_championship")
    expect([ brawn_title.team, brawn_title.name ]).to eq([ mercedes, "World Constructors' Championship" ])
    expect(Team.find_by!(entity_code: "MOT-F1-TEAM-MERCEDES_1954").campaigns.map { it.season.label }).to eq(%w[1954])
    fangio = Player.find_by!(entity_code: "MOT-F1-PLAYER-FANGIO_JUAN")
    expect(fangio.campaigns.where(season: Season.find_by!(entity_code: "MOT-F1-SEASON_1954")).map { it.team.entity_code })
      .to contain_exactly("MOT-F1-TEAM-MASERATI", "MOT-F1-TEAM-MERCEDES_1954")
    expect(Player.find_by!(entity_code: "MOT-F1-PLAYER-DE_KLERK_PETER").campaigns.map { it.team.entity_code }).to eq(%w[MOT-F1-TEAM-ALFA_SPECIAL])
    expect(Campaign.find_by!(entity_code: "MOT-F1-SEASON_1980-TEAM-ALFA_ROMEO_1979").team.mascot).to eq("Alfa Romeo")
  end

  it "gives a team renamed mid-season one campaign that lists both championship entries" do
    import
    midland = Campaign.find_by!(entity_code: "MOT-F1-SEASON_2006-TEAM-ASTON_MARTIN")
    expect(midland.display_name).to eq("MF1 / Spyker MF1")
    expect(midland.details["championship_entries"].map { it.values_at("jolpica_id", "rounds", "placing") }).to eq([ [ "mf1", "1-14", 10 ], [ "spyker_mf1", "15-18", 12 ] ])
    expect(Contestant.find_by!(entity_code: "MOT-F1-SEASON_2006-CHAMPIONSHIP-TEAM-ASTON_MARTIN").placing).to be_nil
  end

  it "places circuits in the municipality a sourced correction names" do
    import
    glen = Game.find_by!(entity_code: "MOT-F1-SEASON_1980-ROUND_14-RACE")
    expect([ glen.name, glen.venue.name, glen.venue.city.name, glen.venue.city.state.name ]).to eq([ "United States Grand Prix", "Watkins Glen", "Dix", "New York" ])
  end

  it "records 1950s shared drives, a driver in two cars and the champion's counted points" do
    import
    french = Game.find_by!(entity_code: "MOT-F1-SEASON_1958-ROUND_06-RACE")
    expect([ french.venue.name, french.venue.country.name ]).to eq([ "Reims-Gueux", "France" ])
    vanwall = french.appearances.joins(:player).where(players: { entity_code: %w[MOT-F1-PLAYER-BROOKS_TONY MOT-F1-PLAYER-LEWIS_EVANS_STUART] })
    # Brooks shared #12 with Lewis-Evans and also drove #10; his better-placed car is the appearance.
    expect(vanwall.map { [ it.player.entity_code.delete_prefix("MOT-F1-PLAYER-"), it.jersey_number, it.statistics["finish_position"] ] })
      .to contain_exactly([ "BROOKS_TONY", "12", 14 ], [ "LEWIS_EVANS_STUART", "12", 14 ])
    expect(vanwall.find_by!(player: Player.find_by!(entity_code: "MOT-F1-PLAYER-BROOKS_TONY")).statistics["additional_cars"].map { it["car_number"] }).to eq(%w[10])

    championship = Contest.find_by!(entity_code: "MOT-F1-SEASON_1958-CHAMPIONSHIP")
    drivers, constructors = %w[f1_drivers_championship f1_constructors_championship].map { championship.title_awards.find_by!(key: it) }
    expect([ drivers.player.entity_code, drivers.details["points"] ]).to eq([ "MOT-F1-PLAYER-HAWTHORN_MIKE", 42 ]) # 49 scored; the best six results counted.
    expect([ constructors.name, constructors.team.entity_code ]).to eq([ "International Cup for F1 Constructors", "MOT-F1-TEAM-VANWALL" ])
    expect(JerseyNumberAssignment.where(start_date: ...Date.new(2014))).to be_empty # Numbers belonged to cars before 2014.
  end
end
