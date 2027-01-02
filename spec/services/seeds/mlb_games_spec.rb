require "rails_helper"
require "tmpdir"

RSpec.describe "MLB game seeds", :seed_library do
  it "imports opening games with everyone who played, and replays without changes" do
    Dir.mktmpdir do |directory|
      path = Seeds::BatchClosure.write(Seeds::BatchClosure.new.rows("mlb_games/2026/03.yaml"), File.join(directory, "mlb.json"))
      expect(Seeds::LibraryImporter.new.call([ path ])[:conflicts]).to be_empty
      replay = Seeds::LibraryImporter.new.call([ path ])
      expect([ replay[:created], replay[:conflicts] ]).to eq([ [], [] ])
    end

    opener = Game.find_by!(entity_code: "BSB-MLB-GAME_823244")
    expect([ opener.name, opener.begin_date.iso8601, opener.stadium.name ]).to eq([ "NYY at SF", "2026-03-25", "Oracle Park" ])
    yankees = opener.away_entry.appearances
    expect([ yankees.where(starter: true).count, yankees.where(starter: false).count ]).to eq([ 10, 3 ])
    expect(yankees.joins(:player).where(players: { entity_code: "BSB-MLB-PLAYER-JUDGE_AARON" }).sole.starter).to be(true)
    expect(Appearance.where.not(jersey_number: nil)).to be_empty
  end
end
