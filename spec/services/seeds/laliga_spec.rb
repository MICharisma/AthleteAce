require "rails_helper"
require "tmpdir"

RSpec.describe "LaLiga seasons", :seed_library do
  before(:context) do
    @rows = Seeds::BatchClosure.new.rows("soccer_leagues/laliga/2025_2026.yaml") # The batch plus the catalog records it references.
  end

  def import
    Dir.mktmpdir do |directory|
      path = File.join(directory, "laliga.json")
      Seeds::BatchClosure.write(@rows, path)
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end
  end

  def club(id) = Team.find_by!(entity_code: "SOC-CLUB-ESPN_#{id}")
  def campaign(abbreviation) = Campaign.find_by!(entity_code: "SOC-LALIGA-SEASON_2025_2026-TEAM-#{abbreviation}")

  it "seeds the league and its 2025–26 season, with the Champions League clubs as LaLiga clubs" do
    import
    league = League.find_by!(entity_code: "SOC-LEAGUE-LALIGA")
    season = Season.find_by!(entity_code: "SOC-LALIGA-SEASON_2025_2026")
    expect([ season.league, season.start_date.iso8601, season.end_date.iso8601 ]).to eq([ league, "2025-08-15", "2026-05-24" ])
    expect(Campaign.where(season: season).count).to eq(20)
    expect([ club(83).league, campaign("BAR").details.slice("rank", "points") ]).to eq([ league, { "rank" => 1, "points" => 94 } ])
  end

  it "keeps memberships active only for clubs in the following season's table" do
    import
    active = Membership.where(league: League.find_by!(entity_code: "SOC-LEAGUE-LALIGA")).to_h { [ it.team.abbreviation, it.active ] }
    expect(active.values_at("BAR", "MLL", "GIR", "OVI")).to eq([ true, false, false, false ])
  end

  it "gives every club its appearance union, binding players by ESPN ID across batches" do
    import
    gonzalez = Player.find_by!(entity_code: "SOC-LALIGA-PLAYER-GONZALEZ_ALFONSO")
    expect(gonzalez.campaigns.map { it.team.abbreviation }).to contain_exactly("SEV", "VIL")
    pedri = campaign("BAR").roster_entries.find_by!(player: Player.find_by!(entity_code: "SOC-UCL-PLAYER-PEDRI"))
    expect(pedri.details.slice("appearances", "starts")).to eq("appearances" => 29, "starts" => 23)
  end

  it "homes each club at the ground of most of its home matches, with reviewed localities" do
    import
    expect([ club(83).stadium.name, club(83).tenancies.map { it.start_date.iso8601 } ]).to eq([ "Spotify Camp Nou", [ "2025-11-22" ] ])
    expect(club(88).stadium.city.name).to eq("Cornellà de Llobregat")
    expect(campaign("VAL").city.name).to eq("Valencia")
  end
end
