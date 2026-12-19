require "rails_helper"
require "tmpdir"

RSpec.describe "FIFA Women's World Cup", :seed_library do
  before(:context) do
    @rows = Seeds::BatchClosure.new.rows("world_cup_women.yaml")
  end

  def import
    Dir.mktmpdir do |directory|
      path = File.join(directory, "world_cup_women.json")
      Seeds::BatchClosure.write(@rows, path)
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end
  end

  def team(abbreviation) = Team.find_by!(entity_code: "SOC-FIFA_WOMEN-TEAM-#{abbreviation}")
  def season(year) = Season.find_by!(entity_code: "SOC-WORLD_CUP_WOMEN-SEASON_#{year}")

  it "seeds women's national teams in FIFA's women's member league, separate from the men's sides" do
    import
    expect(team("ESP").league.entity_code).to eq("SOC-LEAGUE-FIFA_WOMEN")
    expect([ team("ESP").country, team("ENG").country, team("IRL").country ].map(&:abbreviation)).to eq(%w[ES GB IE])
    expect(team("ESP").memberships.sole.conference.abbreviation).to eq("UEFA")
    expect(team("USA").memberships.sole.conference.abbreviation).to eq("CONCACAF")
    expect(team("ESP").entity_code).not_to eq("SOC-FIFA_MEN-TEAM-ESP")
    expect(Team.where(league: League.find_by!(entity_code: "SOC-LEAGUE-FIFA_WOMEN")).count).to eq(32)
  end

  it "records every Women's World Cup champion from 1991 through 2023" do
    import
    expect(Season.where(league: League.find_by!(entity_code: "SOC-LEAGUE-WORLD_CUP_WOMEN")).count).to eq(9)
    expect([ 1991, 1995, 1999, 2003, 2007, 2011, 2015, 2019, 2023 ].map { season(it).champion.abbreviation })
      .to eq(%w[USA NOR USA GER GER JPN USA USA ESP])
    expect([ season(2023).start_date.iso8601, season(2023).end_date.iso8601 ]).to eq(%w[2023-07-20 2023-08-20])
  end

  it "gives each 2023 team its 23-player squad, binding NWSL and WSL players by ESPN ID" do
    import
    campaign = Campaign.find_by!(entity_code: "SOC-WORLD_CUP_WOMEN-SEASON_2023-TEAM-ESP")
    expect([ campaign.details["last_stage"], campaign.roster_entries.count ]).to eq([ "Final", 23 ])
    kerr = Player.find_by!(entity_code: "SOC-NWSL-PLAYER-KERR_SAM")
    expect(kerr.campaigns.map { it.team.abbreviation }).to include("AUS")
    bronze = Player.find_by!(entity_code: "SOC-WSL-PLAYER-BRONZE_LUCY")
    expect(bronze.campaigns.map { it.team.abbreviation }).to include("ENG")
  end
end
