require "rails_helper"
require "tmpdir"

RSpec.describe "WNBA seasons", :seed_library do
  before(:context) do
    @rows = Seeds::BatchClosure.new.rows("wnba/2026") # The batch plus the catalog records it references.
  end

  def import
    Dir.mktmpdir do |directory|
      path = File.join(directory, "wnba.json")
      Seeds::BatchClosure.write(@rows, path)
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end
  end

  def player(code) = Player.find_by!(entity_code: code)
  def campaign(club) = Campaign.find_by!(entity_code: "BKT-WNBA-SEASON_2026-TEAM-#{club}")

  it "seeds the league apart from the NBA, with its 2026 season and conferences" do
    import
    league = League.find_by!(entity_code: "BKT-LEAGUE-WNBA")
    season = Season.find_by!(entity_code: "BKT-WNBA-SEASON_2026")
    expect([ season.league, season.start_date.iso8601, season.end_date.iso8601 ]).to eq([ league, "2026-05-08", "2026-09-24" ])
    expect(Campaign.where(season: season).count).to eq(15)
    expect(campaign("TOR").conference.name).to eq("Eastern Conference")
  end

  it "gives every club its season appearance union, with each club a traded player played for" do
    import
    rosters = Roster.joins(:campaign).where(campaigns: { season_id: campaign("TOR").season_id })
    expect(rosters.map { [ it.kind, it.coverage ] }.uniq).to eq([ %w[season_appearance_union complete] ])
    williams = player("BKT-WNBA-PLAYER-WILLIAMS_KIANA")
    expect(williams.campaigns.map { it.team.abbreviation }).to contain_exactly("LAS", "PHX", "TOR")
  end

  it "counts the Commissioner's Cup final apart from the regular season" do
    import
    stewart = campaign("NYL").roster_entries.find_by!(player: player("BKT-WNBA-PLAYER-STEWART_BREANNA"))
    expect(stewart.details.slice("regular_season_games", "commissioners_cup_final_games", "playoff_games"))
      .to eq("regular_season_games" => 42, "commissioners_cup_final_games" => 1, "playoff_games" => 5)
  end

  it "homes each club at the arena of most of its home games" do
    import
    tempo = Team.find_by!(entity_code: "BKT-WNBA-TEAM-TOR")
    expect([ tempo.stadium.name, campaign("TOR").city.name ]).to eq([ "Coca-Cola Coliseum", "Toronto" ])
    expect(tempo.tenancies.map { [ it.role, it.start_date.iso8601 ] }).to eq([ %w[home 2026-05-08] ])
    expect(Team.find_by!(entity_code: "BKT-WNBA-TEAM-CON").stadium.city.state.name).to eq("Connecticut")
  end
end
