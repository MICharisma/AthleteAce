require "rails_helper"
require "tmpdir"

RSpec.describe "FIFA World Cup", :seed_library do
  before(:context) do
    @rows = Seeds::BatchClosure.new.rows("world_cup.yaml") # The batch plus the catalog records it references.
  end

  def import
    Dir.mktmpdir do |directory|
      path = File.join(directory, "world_cup.json")
      Seeds::BatchClosure.write(@rows, path)
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end
  end

  def team(abbreviation) = Team.find_by!(entity_code: "SOC-FIFA_MEN-TEAM-#{abbreviation}")
  def season(year) = Season.find_by!(entity_code: "SOC-WORLD_CUP-SEASON_#{year}")

  it "seeds national teams in FIFA's member league, each representing a country in a confederation" do
    import
    expect(team("ESP").league.entity_code).to eq("SOC-LEAGUE-FIFA_MEN")
    expect([ team("ESP").country, team("ENG").country, team("SCO").country ].map(&:abbreviation)).to eq(%w[ES GB GB])
    expect(team("ITA").memberships.sole.conference.abbreviation).to eq("UEFA")
    expect(team("USA").memberships.sole.conference.abbreviation).to eq("CONCACAF")
    expect(Team.national.count).to eq(49)
  end

  it "records every tournament's champion, counting West Germany's titles as Germany's" do
    import
    expect(Season.where(league: League.find_by!(entity_code: "SOC-LEAGUE-WORLD_CUP")).count).to eq(23)
    expect([ 1930, 1950, 1954, 2014, 2026 ].map { season(it).champion.abbreviation }).to eq(%w[URU URU GER GER ESP])
    expect(season(1954).comments.join).to include("West Germany")
    expect([ season(2026).start_date.iso8601, season(2026).end_date.iso8601 ]).to eq(%w[2026-06-11 2026-07-19])
  end

  it "gives each 2026 team its squad, binding club players by ESPN ID" do
    import
    campaign = Campaign.find_by!(entity_code: "SOC-WORLD_CUP-SEASON_2026-TEAM-ESP")
    expect([ campaign.details["last_stage"], campaign.roster_entries.count ]).to eq([ "Final", 26 ])
    expect(Player.find_by!(entity_code: "SOC-UCL-PLAYER-GARCIA_JOAN").campaigns).to include(campaign)
    adingra = Player.find_by!(entity_code: "SOC-EPL-PLAYER-ADINGRA_SIMON")
    expect(adingra.campaigns.map { it.team.abbreviation }).to eq([ "CIV" ])
  end
end
