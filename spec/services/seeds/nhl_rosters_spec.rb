require "rails_helper"
require "tmpdir"

RSpec.describe "Past NHL season rosters", :seed_library do
  # One traded player per season: both clubs list them on their appearance unions.
  TRADED = {
    "2015_2016" => { player: "HCK-NHL-PLAYER-REIMER_JAMES", clubs: %w[TOR SJS] }, # Toronto to San Jose, February 2016.
    "2016_2017" => { player: "HCK-NHL-PLAYER-SHATTENKIRK_KEVIN", clubs: %w[STL WSH] }, # St. Louis to Washington, February 2017.
    "2017_2018" => { player: "HCK-NHL-PLAYER-DUCHENE_MATT", clubs: %w[COL OTT] }, # Colorado to Ottawa, November 2017.
    "2018_2019" => { player: "HCK-NHL-PLAYER-FIALA_KEVIN", clubs: %w[MIN NSH] }, # Nashville to Minnesota, February 2019.
    "2019_2020" => { player: "HCK-NHL-PLAYER-GOODROW_BARCLAY", clubs: %w[SJS TBL] }, # San Jose to Tampa Bay, February 2020.
    "2020_2021" => { player: "HCK-NHL-PLAYER-MANTHA_ANTHONY", clubs: %w[DET WSH] } # Detroit to Washington, April 2021.
  }.freeze

  before(:context) do
    @rows_by_season = TRADED.keys.to_h { |season| [ season, Seeds::BatchClosure.new.rows("nhl_rosters/#{season}") ] }
  end

  def import(season)
    Dir.mktmpdir do |directory|
      path = File.join(directory, "nhl_rosters.json")
      Seeds::BatchClosure.write(@rows_by_season.fetch(season), path)
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end
  end

  def player(code) = Player.find_by!(entity_code: code)
  def campaign(season, club) = Campaign.find_by!(entity_code: "HCK-NHL-SEASON_#{season}-TEAM-#{club}")

  it "gives every club its season appearance union, with both sides of a trade" do
    import("2015_2016")
    season = Season.find_by!(entity_code: "HCK-NHL-SEASON_2015_2016")
    rosters = Roster.joins(:campaign).where(campaigns: { season_id: season.id })
    expect(rosters.map { [ it.kind, it.coverage ] }.uniq).to eq([ %w[season_appearance_union complete] ])
    expect(rosters.count).to eq(30)
    expect(campaign("2015_2016", "TOR").roster_entries.count).to eq(46)
    reimer = player(TRADED.fetch("2015_2016").fetch(:player))
    expect(reimer.campaigns.where(season: season).map { it.team.abbreviation }).to contain_exactly(*TRADED.fetch("2015_2016").fetch(:clubs))
  end

  it "counts players who appeared only in the playoffs" do
    import("2015_2016")
    aberg = campaign("2015_2016", "NSH").roster_entries.find_by!(player: player("HCK-NHL-PLAYER-ABERG_PONTUS"))
    expect(aberg.details.slice("regular_season_games", "playoff_games")).to eq("playoff_games" => 2)
  end

  it "binds players the catalog already has by NHL ID, including a legacy code" do
    import("2015_2016")
    expect(campaign("2015_2016", "EDM").activated_players).to include(player("HCK-NHL-PLAYER-MCDAVID_CONNOR"))
    expect(campaign("2015_2016", "NYI").activated_players).to include(player("HCK-NHL-CHI-2010-LEDDY_NICK"))
    expect(Player.where(entity_code: "HCK-NHL-PLAYER-LEDDY_NICK")).to be_empty
  end

  TRADED.except("2015_2016").each do |season, example|
    it "lists both clubs for a #{season.tr('_', '–')} trade" do
      import(season)
      traded = player(example.fetch(:player))
      expect(traded.campaigns.where(season: Season.find_by!(entity_code: "HCK-NHL-SEASON_#{season}")).map { it.team.abbreviation })
        .to contain_exactly(*example.fetch(:clubs))
    end
  end
end
