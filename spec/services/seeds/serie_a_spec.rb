require "rails_helper"
require "tmpdir"

RSpec.describe "Serie A seasons", :seed_library do
  before(:context) do
    @rows = Seeds::BatchClosure.new.rows("soccer_leagues/serie_a/2025_2026.yaml")
  end

  def import
    Dir.mktmpdir do |directory|
      path = File.join(directory, "serie_a.json")
      Seeds::BatchClosure.write(@rows, path)
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end
  end

  def club(id) = Team.find_by!(entity_code: "SOC-CLUB-ESPN_#{id}")
  def campaign(abbreviation) = Campaign.find_by!(entity_code: "SOC-SERIE_A-SEASON_2025_2026-TEAM-#{abbreviation}")

  it "seeds the league and its 2025–26 season, with the Champions League clubs as Serie A clubs" do
    import
    league = League.find_by!(entity_code: "SOC-LEAGUE-SERIE_A")
    season = Season.find_by!(entity_code: "SOC-SERIE_A-SEASON_2025_2026")
    expect([ season.league, season.start_date.iso8601, season.end_date.iso8601 ]).to eq([ league, "2025-08-23", "2026-05-24" ])
    expect(Campaign.where(season: season).count).to eq(20)
    expect([ club(110).league, campaign("INT").details.slice("rank", "points") ]).to eq([ league, { "rank" => 1, "points" => 87 } ])
  end

  it "keeps memberships active only for clubs in the following season's table" do
    import
    active = Membership.where(league: League.find_by!(entity_code: "SOC-LEAGUE-SERIE_A")).to_h { [ it.team.abbreviation, it.active ] }
    expect(active.values_at("INT", "CRE", "VER", "PIS")).to eq([ true, false, false, false ])
  end

  it "gives every club its appearance union, binding players by ESPN ID across batches" do
    import
    luperto = Player.find_by!(entity_code: "SOC-SERIE_A-PLAYER-LUPERTO_SEBASTIANO")
    expect(luperto.campaigns.map { it.team.abbreviation }).to contain_exactly("CAG", "CRE")
    sommer = campaign("INT").roster_entries.find_by!(player: Player.find_by!(entity_code: "SOC-UCL-PLAYER-SOMMER_YANN"))
    expect(sommer.details.slice("appearances", "starts")).to eq("appearances" => 33, "starts" => 33)
  end

  it "homes each club at the ground of most of its home matches, with shared grounds and reviewed localities" do
    import
    expect([ club(110).stadium.name, club(103).stadium.name ]).to eq([ "San Siro", "San Siro" ])
    expect(club(110).stadium).to eq(club(103).stadium)
    expect([ club(104).stadium.name, club(112).stadium.name ]).to eq([ "Stadio Olimpico", "Stadio Olimpico" ])
    expect(club(104).stadium).to eq(club(112).stadium)
    expect(club(3997).stadium.city.name).to eq("Reggio Emilia")
    expect(campaign("NAP").city.name).to eq("Napoli")
  end
end
