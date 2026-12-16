require "rails_helper"

RSpec.describe TeamNaming, type: :model do
  let(:team) { create :team, territory: "Las Vegas", mascot: "Raiders" }
  let(:raiders) { Nickname.create! text: "Raiders" }

  it "names a team from its territory and shared nickname, or an override" do
    expect(described_class.new(team: team, territory: "Oakland", nickname: raiders).name).to eq("Oakland Raiders")
    expect(described_class.new(team: team, territory: "Washington", display_name: "Washington Football Team").name).to eq("Washington Football Team")
  end

  it "shares one nickname row across teams regardless of case" do
    expect(Nickname.new(text: " #{raiders.text.downcase} ")).not_to be_valid
    described_class.create! team: create(:team), nickname: raiders, territory: "Los Angeles"
    described_class.create! team: team, nickname: raiders, territory: "Oakland"
    expect(raiders.teams.count).to eq(2)
  end

  it "rejects overlapping namings for one team, in the model and the database" do
    described_class.create! team: team, nickname: raiders, territory: "Oakland", start_date: "1995-07-01", end_date: "2020-01-21"
    overlapping = described_class.new(team: team, nickname: raiders, territory: "Las Vegas", start_date: "2019-01-01")
    expect(overlapping).not_to be_valid
    expect { overlapping.save! validate: false }.to raise_error(ActiveRecord::StatementInvalid, /team_namings_do_not_overlap/)
    expect(described_class.new(team: team, nickname: raiders, territory: "Las Vegas", start_date: "2020-01-22")).to be_valid
  end

  it "gives a team its name on a date, falling back to the cached current name" do
    described_class.create! team: team, nickname: raiders, territory: "Oakland", start_date: "1995-07-01", end_date: "2020-01-21"
    expect(team.name_on(Date.new(2010, 1, 1))).to eq("Oakland Raiders")
    expect(team.name_on(Date.new(2023, 1, 1))).to eq("Las Vegas Raiders")
    expect(team.name_on(nil)).to eq("Las Vegas Raiders")
  end

  it "formats year bounds for explicit dates, closed season-level namings, and active vs defunct teams" do
    closed = described_class.create!(team: team, nickname: raiders, territory: "Oakland", start_date: "1995-07-01", end_date: "2020-01-21")
    open_explicit = described_class.create!(team: team, nickname: raiders, territory: "Las Vegas", start_date: "2020-01-22")
    single_year_team = create(:team, territory: "Washington", mascot: "Commanders")
    single_year = described_class.create!(team: single_year_team, display_name: "Washington Football Team", start_date: "2020-01-01", end_date: "2020-12-31")

    expect(closed.years_label).to eq("1995–2020")
    expect(open_explicit.years_label).to eq("2020–present")
    expect(single_year.years_label).to eq("2020")

    wnba = create(:league, abbreviation: "WNBA")
    aces = create(:team, league: wnba, territory: "Las Vegas", mascot: "Aces")
    create(:membership, team: aces, league: wnba, active: true)
    stars_nickname = Nickname.create!(text: "Stars")
    aces_nickname = Nickname.create!(text: "Aces")
    sas = described_class.create!(
      team: aces,
      nickname: stars_nickname,
      territory: "San Antonio",
      start_date: "2016-05-14",
      end_date: "2018-05-17",
      details: { "bounds" => "season_level", "first_season" => "BKT-WNBA-SEASON_2016", "last_season" => "BKT-WNBA-SEASON_2017" }
    )
    lva = described_class.create!(
      team: aces,
      nickname: aces_nickname,
      territory: "Las Vegas",
      start_date: "2018-05-18",
      details: { "bounds" => "season_level", "first_season" => "BKT-WNBA-SEASON_2018", "last_season" => "BKT-WNBA-SEASON_2026" }
    )

    expect(sas.years_label).to eq("2016–2017")
    expect(lva.years_label).to eq("2018–present")

    nhl = create(:league, abbreviation: "NHL")
    coyotes = create(:team, league: nhl, territory: "Arizona", mascot: "Coyotes")
    coyotes_nickname = Nickname.create!(text: "Coyotes")
    ari = described_class.create!(
      team: coyotes,
      nickname: coyotes_nickname,
      territory: "Arizona",
      start_date: "2014-10-08",
      details: { "bounds" => "season_level", "first_season" => "HCK-NHL-SEASON_2014_2015", "last_season" => "HCK-NHL-SEASON_2023_2024" }
    )
    expect(ari.years_label).to eq("2014–2024")
  end
end
