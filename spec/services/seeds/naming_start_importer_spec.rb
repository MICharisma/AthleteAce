require "rails_helper"
require "tmpdir"

RSpec.describe Seeds::NamingStartImporter do
  let!(:team) { create :team, entity_code: "BSB-MLB-TEAM-TB" }
  let!(:nickname) { Nickname.create! text: "Rays", entity_code: "NICKNAME-RAYS" }
  let!(:naming) do
    TeamNaming.create! team: team, nickname: nickname, territory: "Tampa Bay", abbreviation: "TB",
      start_date: "2016-04-03", end_date: nil, entity_code: "BSB-MLB-TEAM-TB-NAMING-2016",
      details: { "bounds" => "season_level", "first_season" => "BSB-MLB-SEASON_2016" }
  end

  def records(territory: "Tampa Bay", aliases: [ "BSB-MLB-TEAM-TB-NAMING-2016" ], start_date: "2008-03-25")
    Dir.mktmpdir do |directory|
      path = File.join(directory, "namings.json")
      File.write(path, JSON.generate(format: "micharisma-seeds/v1", namespace: "MIC", catalog: "ALA", records: [
        { type: "TeamNaming", code: "BSB-MLB-TEAM-TB-NAMING-2008", aliases: aliases,
          attributes: { territory: territory, abbreviation: "TB", start_date: start_date,
            details: { bounds: "season_level", first_season: "BSB-MLB-SEASON_2008" } },
          references: { team: "BSB-MLB-TEAM-TB", nickname: "NICKNAME-RAYS" } }
      ]))
      Seeds::LibraryImporter.new.read([ path ])
    end
  end

  it "moves the start back, then leaves the naming unchanged" do
    report = described_class.new(records: records).call
    expect(report[:updated]).to eq([ "BSB-MLB-TEAM-TB-NAMING-2008" ])
    expect(naming.reload.start_date).to eq(Date.new(2008, 3, 25))
    expect(naming.details).to eq("bounds" => "season_level", "first_season" => "BSB-MLB-SEASON_2008")
    expect(naming.entity_code).to eq("BSB-MLB-TEAM-TB-NAMING-2016")
    expect(described_class.new(records: records).call[:unchanged]).to eq([ "BSB-MLB-TEAM-TB-NAMING-2008" ])
  end

  it "leaves a naming alone when another value differs" do
    report = described_class.new(records: records(territory: "Tampa")).call
    expect(report[:conflicts].map { it[:reason] }).to eq([ "territory also differ" ])
    expect(naming.reload.start_date).to eq(Date.new(2016, 4, 3))
  end

  it "never moves a start later" do
    report = described_class.new(records: records(start_date: "2017-04-02")).call
    expect(report[:conflicts].map { it[:reason] }).to eq([ "the library start is not earlier" ])
    expect(naming.reload.start_date).to eq(Date.new(2016, 4, 3))
  end

  it "ignores a naming the library does not list under an earlier code" do
    report = described_class.new(records: records(aliases: [])).call
    expect(report.values).to all(be_empty)
  end

  it "reports a move that would overlap another naming" do
    TeamNaming.create! team: team, territory: "Tampa Bay", display_name: "Tampa Bay Devil Rays", abbreviation: "TB",
      start_date: "2000-03-29", end_date: "2008-03-24", entity_code: "BSB-MLB-TEAM-TB-NAMING-2000"
    report = described_class.new(records: records(start_date: "2007-04-02")).call
    expect(report[:conflicts].map { it[:reason] }).to eq([ "Namings for this team cannot overlap" ])
    expect(naming.reload.start_date).to eq(Date.new(2016, 4, 3))
  end
end
