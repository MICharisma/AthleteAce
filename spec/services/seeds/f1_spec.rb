require "rails_helper"
require "tmpdir"

RSpec.describe "Formula One seeds", :seed_library do
  before(:context) do
    # The season batches plus the catalog records they reference.
    @rows = Seeds::BatchClosure.new.rows("f1/1958", "f1/2025", "f1/2026")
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
    expect(audi.campaigns.joins(:season).order("seasons.label").map { [ it.season.label, it.display_name ] }).to eq([ %w[2025 Sauber], %w[2026 Audi] ])
    expect(Player.find_by!(entity_code: "MOT-F1-PLAYER-HULKENBERG_NICO").campaigns.map(&:team).uniq).to eq([ audi ])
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
