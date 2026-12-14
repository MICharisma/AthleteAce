require "rails_helper"
require "tmpdir"

RSpec.describe "Past NHL season rosters", :seed_library do
  before(:context) do
    @rows = Seeds::BatchClosure.new.rows("nhl_rosters/2015_2016") # The batch plus the catalog records it references.
  end

  def import
    Dir.mktmpdir do |directory|
      path = File.join(directory, "nhl_rosters.json")
      Seeds::BatchClosure.write(@rows, path)
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end
  end

  def player(code) = Player.find_by!(entity_code: code)
  def campaign(club) = Campaign.find_by!(entity_code: "HCK-NHL-SEASON_2015_2016-TEAM-#{club}")

  it "gives every club its season appearance union, with both sides of a trade" do
    import
    season = Season.find_by!(entity_code: "HCK-NHL-SEASON_2015_2016")
    rosters = Roster.joins(:campaign).where(campaigns: { season_id: season.id })
    expect(rosters.map { [ it.kind, it.coverage ] }.uniq).to eq([ %w[season_appearance_union complete] ])
    expect(rosters.count).to eq(30)
    expect(campaign("TOR").roster_entries.count).to eq(46)
    reimer = player("HCK-NHL-PLAYER-REIMER_JAMES") # Traded from Toronto to San Jose in February 2016.
    expect(reimer.campaigns.where(season: season).map { it.team.abbreviation }).to contain_exactly("TOR", "SJS")
  end

  it "counts players who appeared only in the playoffs" do
    import
    aberg = campaign("NSH").roster_entries.find_by!(player: player("HCK-NHL-PLAYER-ABERG_PONTUS"))
    expect(aberg.details.slice("regular_season_games", "playoff_games")).to eq("playoff_games" => 2)
  end

  it "binds players the catalog already has by NHL ID, including a legacy code" do
    import
    expect(campaign("EDM").activated_players).to include(player("HCK-NHL-PLAYER-MCDAVID_CONNOR"))
    expect(campaign("NYI").activated_players).to include(player("HCK-NHL-CHI-2010-LEDDY_NICK"))
    expect(Player.where(entity_code: "HCK-NHL-PLAYER-LEDDY_NICK")).to be_empty
  end
end
