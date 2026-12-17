require "rails_helper"
require "tmpdir"

RSpec.describe "Bundesliga seasons", :seed_library do
  before(:context) do
    @rows = Seeds::BatchClosure.new.rows("soccer_leagues/bundesliga/2025_2026.yaml")
  end

  def import
    Dir.mktmpdir do |directory|
      path = File.join(directory, "bundesliga.json")
      Seeds::BatchClosure.write(@rows, path)
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end
  end

  def club(id) = Team.find_by!(entity_code: "SOC-CLUB-ESPN_#{id}")
  def campaign(abbreviation) = Campaign.find_by!(entity_code: "SOC-BUNDESLIGA-SEASON_2025_2026-TEAM-#{abbreviation}")

  it "seeds the league and its 2025–26 season, with the Champions League clubs as Bundesliga clubs" do
    import
    league = League.find_by!(entity_code: "SOC-LEAGUE-BUNDESLIGA")
    season = Season.find_by!(entity_code: "SOC-BUNDESLIGA-SEASON_2025_2026")
    expect([ season.league, season.start_date.iso8601, season.end_date.iso8601 ]).to eq([ league, "2025-08-22", "2026-05-16" ])
    expect(Campaign.where(season: season).count).to eq(18)
    expect([ club(132).league, campaign("MUN").details.slice("rank", "points") ]).to eq([ league, { "rank" => 1, "points" => 89 } ])
  end

  it "keeps memberships active only for clubs in the following season's table" do
    import
    active = Membership.where(league: League.find_by!(entity_code: "SOC-LEAGUE-BUNDESLIGA")).to_h { [ it.team.abbreviation, it.active ] }
    expect(active.values_at("MUN", "WOB", "HDH", "STP")).to eq([ true, false, false, false ])
  end

  it "gives every club its appearance union, binding players by ESPN ID across batches" do
    import
    tietz = Player.find_by!(entity_code: "SOC-BUNDESLIGA-PLAYER-TIETZ_PHILLIP")
    expect(tietz.campaigns.map { it.team.abbreviation }).to contain_exactly("FCA", "M05")
    kane = campaign("MUN").roster_entries.find_by!(player: Player.find_by!(entity_code: "SOC-UCL-PLAYER-KANE_HARRY"))
    expect(kane.details.slice("appearances", "starts")).to eq("appearances" => 31, "starts" => 25)
  end

  it "homes each club at the ground of most of its home matches, with reviewed localities" do
    import
    expect([ club(132).stadium.name, club(132).tenancies.map { it.start_date.iso8601 } ]).to eq([ "Allianz Arena", [ "2025-08-22" ] ])
    expect(club(124).stadium.city.name).to eq("Dortmund")
    expect(campaign("STP").city.name).to eq("Hamburg")
  end
end
