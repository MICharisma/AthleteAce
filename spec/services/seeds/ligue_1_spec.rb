require "rails_helper"
require "tmpdir"

RSpec.describe "Ligue 1 seasons", :seed_library do
  before(:context) do
    @rows = Seeds::BatchClosure.new.rows("soccer_leagues/ligue_1/2025_2026.yaml")
  end

  def import
    Dir.mktmpdir do |directory|
      path = File.join(directory, "ligue_1.json")
      Seeds::BatchClosure.write(@rows, path)
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end
  end

  def club(id) = Team.find_by!(entity_code: "SOC-CLUB-ESPN_#{id}")
  def campaign(abbreviation) = Campaign.find_by!(entity_code: "SOC-LIGUE_1-SEASON_2025_2026-TEAM-#{abbreviation}")

  it "seeds the league and its 2025–26 season, with the Champions League clubs as Ligue 1 clubs" do
    import
    league = League.find_by!(entity_code: "SOC-LEAGUE-LIGUE_1")
    season = Season.find_by!(entity_code: "SOC-LIGUE_1-SEASON_2025_2026")
    expect([ season.league, season.start_date.iso8601, season.end_date.iso8601 ]).to eq([ league, "2025-08-15", "2026-05-17" ])
    expect(Campaign.where(season: season).count).to eq(18)
    expect([ club(160).league, campaign("PSG").details.slice("rank", "points") ]).to eq([ league, { "rank" => 1, "points" => 76 } ])
  end

  it "keeps memberships active only for clubs in the following season's table" do
    import
    active = Membership.where(league: League.find_by!(entity_code: "SOC-LEAGUE-LIGUE_1")).to_h { [ it.team.abbreviation, it.active ] }
    expect(active.values_at("PSG", "NAN", "METZ")).to eq([ true, false, false ])
  end

  it "gives every club its appearance union, binding players by ESPN ID across batches" do
    import
    edjouma = Player.find_by!(entity_code: "SOC-LIGUE_1-PLAYER-EDJOUMA_NOAH")
    expect(edjouma.campaigns.map { it.team.abbreviation }).to contain_exactly("LILL", "TOU")
    vitinha = campaign("PSG").roster_entries.find_by!(player: Player.find_by!(entity_code: "SOC-UCL-PLAYER-VITINHA"))
    expect(vitinha.details.slice("appearances", "starts")).to eq("appearances" => 29, "starts" => 24)
  end

  it "homes each club at the ground of most of its home matches, with reviewed localities" do
    import
    expect([ club(160).stadium.name, club(160).tenancies.map { it.start_date.iso8601 } ]).to eq([ "Parc des Princes", [ "2025-08-22" ] ])
    expect(club(174).stadium.city.name).to eq("Fontvieille")
    expect(club(174).stadium.city.state.country.entity_code).to eq("COUNTRY-MC")
    expect(campaign("LILL").city.name).to eq("Villeneuve-d'Ascq")
  end
end
