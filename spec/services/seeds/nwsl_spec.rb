require "rails_helper"
require "tmpdir"

RSpec.describe "NWSL seasons", :seed_library do
  before(:context) do
    @rows = Seeds::BatchClosure.new.rows("soccer_leagues/nwsl/2026.yaml") # The batch plus the catalog records it references.
  end

  def import
    Dir.mktmpdir do |directory|
      path = File.join(directory, "nwsl.json")
      Seeds::BatchClosure.write(@rows, path)
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end
  end

  def club(id) = Team.find_by!(entity_code: "SOC-CLUB-ESPN_#{id}")
  def campaign(abbreviation) = Campaign.find_by!(entity_code: "SOC-NWSL-SEASON_2026-TEAM-#{abbreviation}")
  def player(code) = Player.find_by!(entity_code: "SOC-NWSL-PLAYER-#{code}")

  it "seeds the league and its 2026 season, with playoff dates and the champion" do
    import
    league = League.find_by!(entity_code: "SOC-LEAGUE-NWSL")
    season = Season.find_by!(entity_code: "SOC-NWSL-SEASON_2026")
    expect([ season.league, season.label, season.start_date.iso8601, season.end_date.iso8601 ]).to eq([ league, "2026", "2026-03-13", "2026-11-01" ])
    expect([ season.playoff_start_date.iso8601, season.playoff_end_date.iso8601, season.champion ]).to eq([ "2026-11-06", "2026-11-21", club(20907) ])
    expect(Campaign.where(season: season).count).to eq(16)
    expect(campaign("GFC").details.slice("rank", "points")).to eq("rank" => 1, "points" => 61)
  end

  it "keeps every club an active member while ESPN lists it" do
    import
    expect(Membership.where(league: League.find_by!(entity_code: "SOC-LEAGUE-NWSL")).pluck(:active)).to eq([ true ] * 16)
  end

  it "gives every club its appearance union, listing a player who moved under each club she played for" do
    import
    expect(player("SENTNOR_ALLY").campaigns.map { it.team.abbreviation }).to contain_exactly("KC", "LA")
    expect(player("KUNDANANJI_RACHEAL").campaigns.map { it.team.abbreviation }).to eq([ "BAY" ])
    wilson = campaign("POR").roster_entries.find_by!(player: player("WILSON_SOPHIA"))
    expect(wilson.details.slice("appearances", "starts")).to eq("appearances" => 28, "starts" => 25)
  end

  it "homes each club at the ground of most of its home matches, with reviewed localities" do
    import
    expect([ club(131562).stadium.name, club(131563).stadium.city.name ]).to eq([ "Gillette Stadium", "Centennial" ])
    expect(club(15360).stadium.city.state.name).to eq("Illinois")
    expect(campaign("LOU").city.state.name).to eq("Kentucky")
  end
end
