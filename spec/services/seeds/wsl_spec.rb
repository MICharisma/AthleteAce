require "rails_helper"
require "tmpdir"

RSpec.describe "Women's Super League seasons", :seed_library do
  before(:context) do
    @rows = Seeds::BatchClosure.new.rows("soccer_leagues/wsl/2025_2026.yaml")
  end

  def import
    Dir.mktmpdir do |directory|
      path = File.join(directory, "wsl.json")
      Seeds::BatchClosure.write(@rows, path)
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end
  end

  def club(id) = Team.find_by!(entity_code: "SOC-CLUB-ESPN_#{id}")
  def campaign(abbreviation) = Campaign.find_by!(entity_code: "SOC-WSL-SEASON_2025_2026-TEAM-#{abbreviation}")

  it "seeds the league and its 2025–26 season, with women's clubs kept separate from the men's EPL clubs" do
    import
    league = League.find_by!(entity_code: "SOC-LEAGUE-WSL")
    season = Season.find_by!(entity_code: "SOC-WSL-SEASON_2025_2026")
    expect([ season.league, season.start_date.iso8601, season.end_date.iso8601 ]).to eq([ league, "2025-09-05", "2026-05-16" ])
    expect(Campaign.where(season: season).count).to eq(12)
    expect([ club(19257).league, campaign("MNC").details.slice("rank", "points") ]).to eq([ league, { "rank" => 1, "points" => 55 } ])
    expect([ club(19973).abbreviation, club(19973).league ]).to eq([ "ARS", league ])
  end

  it "keeps memberships active only for clubs in the following season's table" do
    import
    active = Membership.where(league: League.find_by!(entity_code: "SOC-LEAGUE-WSL")).to_h { [ it.team.abbreviation, it.active ] }
    expect(active.values_at("MNC", "CHE", "LEI")).to eq([ true, true, false ])
  end

  it "gives every club its appearance union, binding players by ESPN ID across batches" do
    import
    nighswonger = Player.find_by!(entity_code: "SOC-NWSL-PLAYER-NIGHSWONGER_JENNA")
    expect(nighswonger.campaigns.map { it.team.abbreviation }).to contain_exactly("ARS", "AVL")
    kerr = campaign("CHE").roster_entries.find_by!(player: Player.find_by!(entity_code: "SOC-NWSL-PLAYER-KERR_SAM"))
    expect(kerr.details.slice("appearances", "starts")).to eq("appearances" => 18, "starts" => 5)
  end

  it "homes each club at the ground of most of its home matches, with reviewed localities" do
    import
    expect([ club(19970).stadium.name, club(19970).tenancies.map { it.start_date.iso8601 } ]).to eq([ "Kingsmeadow", [ "2025-09-21" ] ])
    expect(club(20061).stadium.city.name).to eq("Leigh")
    expect(campaign("LCL").city.name).to eq("Bromley")
  end
end
