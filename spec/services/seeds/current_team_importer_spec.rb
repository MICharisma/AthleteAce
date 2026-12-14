require "rails_helper"

RSpec.describe Seeds::CurrentTeamImporter do
  let(:league) { create(:league) }
  let(:reds) { create(:team, league: league) }
  let(:cubs) { create(:team, league: league) }
  let(:previous) { create(:season, league: league, year: create(:year, number: 2025)) }
  let(:latest) { create(:season, league: league, year: create(:year, number: 2026)) }

  def list(player, team, season, roster: false)
    campaign = Campaign.find_or_create_by!(team: team, season: season)
    if roster
      Roster.find_or_create_by!(campaign: campaign, kind: "full_season_inventory").roster_entries.create!(player: player)
    else
      Activation.create!(player: player, campaign: campaign)
    end
  end

  it "uses each league's latest rostered season, skips traded players, and preserves existing teams" do
    moved = create(:player, team: nil)
    list moved, reds, previous
    list moved, cubs, latest, roster: true
    departed = create(:player, team: nil)
    list departed, reds, previous
    traded = create(:player, team: nil)
    list traded, reds, latest
    list traded, cubs, latest, roster: true
    kept = create(:player, team: reds)
    list kept, cubs, latest
    create(:season, league: league, year: create(:year, number: 2027))

    report = described_class.new.call
    expect(moved.reload.team).to eq(cubs)
    expect([ departed, traded, kept ].map { |player| player.reload.team_id }).to eq([ nil, nil, reds.id ])
    expect(report[:updated]).to eq([ moved.id ])
    expect(report[:ambiguous]).to eq([ { player_id: traded.id, team_ids: [ reds.id, cubs.id ].sort } ])
    expect(report[:conflicts]).to eq([ { player_id: kept.id, existing: reds.id, incoming: cubs.id } ])

    replay = described_class.new.call
    expect(replay[:updated]).to be_empty
    expect(replay[:unchanged]).to eq([ moved.id ])
  end

  it "keeps a called-up player with their club rather than their national team" do
    spain = create(:team, territory: "Spain", mascot: nil, represented_country: create(:country))
    world_cup = create(:season, year: latest.year)
    called_up = create(:player, team: nil)
    list called_up, reds, latest
    list called_up, spain, world_cup, roster: true
    squad_only = create(:player, team: nil)
    list squad_only, spain, world_cup, roster: true

    report = described_class.new.call
    expect([ called_up, squad_only ].map { |player| player.reload.team_id }).to eq([ reds.id, nil ])
    expect(report[:ambiguous]).to be_empty
  end
end
