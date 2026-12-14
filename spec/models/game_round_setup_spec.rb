require "rails_helper"

RSpec.describe GameRoundSetup do
  let(:ace) { create(:ace) }
  let(:league) { create(:league) }
  let!(:team) { create(:team, league: league) }
  let!(:other_team) { create(:team, league: league) }
  let!(:player) { create(:player, team: team, active: true) }

  it "shortens a small pool without repeating names and keeps choices in the league" do
    create(:player, team: other_team, active: false)
    create(:player)
    setup = described_class.new game_type: "player_team_match", league_id: league.id, length: 20
    expect(setup.available_count).to eq(1)
    round = setup.start! ace
    expect(round.questions.size).to eq(1)
    expect(round.length).to eq(1)
    expect(setup.question_count).to eq(1)
    expect(round.questions.map { |q| q.fetch("subject_id") }.uniq).to eq([ player.id ])
    expect(round.questions.flat_map { |q| q.fetch("choices").map { |c| c.fetch("id") } }.uniq).to match_array([ team.id, other_team.id ])
    expect(round.reload.questions).to eq(round.questions)
    expect(round.scope["length"]).to eq(20)
    expect(described_class.new(league_id: league.id, include_inactive: true).available_count).to eq(2)
  end

  it "spreads questions across selected teams without repeating players when coverage is uneven" do
    create_list(:player, 17, team: team, active: true)
    [ other_team, create(:team, league: league), create(:team, league: league) ].each do |club|
      create_list(:player, 2, team: club, active: true)
    end
    setup = described_class.new(team_ids: league.teams.pluck(:id))
    round = setup.start!(ace)
    expect(round.questions.map { |question| question.fetch("subject_id") }.uniq.size).to eq(10)
    expect(round.questions.map { |question| question.fetch("target_id") }.tally.values.sort).to eq([ 2, 2, 2, 4 ])
    expect(setup.pool_coverage.map { |entry| entry.fetch(:count) }.sort).to eq([ 2, 2, 2, 18 ])
  end

  it "gives two selected teams five questions each when both have enough players" do
    create_list(:player, 5, team: team, active: true)
    create_list(:player, 6, team: other_team, active: true)
    round = described_class.new(team_ids: [ team.id, other_team.id ]).start!(ace)
    expect(round.questions.map { |question| question.fetch("target_id") }.tally).to eq(team.id => 5, other_team.id => 5)
  end

  it "snapshots stored palettes so later team edits cannot change a saved round" do
    team.update!(primary_color: "#006BB6", secondary_color: "#F58426")
    round = described_class.new(team_id: team.id).start!(ace)
    question = round.questions.first
    choice = question.fetch("choices").find { |entry| entry.fetch("id") == team.id }
    expect(question).to include("subject_primary_color" => "#006BB6", "subject_secondary_color" => "#F58426",
      "subject_text_color" => "#FFFFFF")
    expect(choice).to include("primary_color" => "#006BB6", "secondary_color" => "#F58426", "text_color" => "#FFFFFF")
    team.update!(primary_color: "#FFFFFF", secondary_color: "#000000")
    expect(round.reload.questions.first).to eq(question)
  end

  it "snapshots the current number and keeps old rounds independent of later number changes" do
    assignment = JerseyNumberAssignment.create!(player: player, team: team, number: "00", start_date: Date.current - 2.years)
    round = described_class.new(team_id: team.id).start!(ace)
    expect(round.questions.first["subject_jersey_number"]).to eq("00")
    assignment.update!(end_date: Date.current - 1.day)
    JerseyNumberAssignment.create!(player: player, team: team, number: "7", start_date: Date.current)
    expect(round.reload.questions.first["subject_jersey_number"]).to eq("00")
    expect(described_class.new(team_id: team.id).start!(ace).questions.first["subject_jersey_number"]).to eq("7")
  end

  it "keeps explicit pair drills focused and allows unclassified active status" do
    third = create(:team, league: league)
    create(:player, team: third)
    create(:player, team: other_team, active: nil)
    setup = described_class.new team_ids: [ team.id.to_s, other_team.id.to_s ]
    expect(setup.available_count).to eq(2)
    expect(setup.start!(ace).questions.flat_map { |q| q.fetch("choices").map { |c| c.fetch("id") } }.uniq).to match_array([ team.id, other_team.id ])
  end

  it "supports a single checked team with other teams in its league as answer choices" do
    setup = described_class.new(team_ids: [ team.id.to_s ])
    expect(setup.available_count).to eq(1)
    round = setup.start!(ace)
    expect(round.questions.map { |q| q.fetch("subject_id") }.uniq).to eq([ player.id ])
    expect(round.questions.flat_map { |q| q.fetch("choices").map { |c| c.fetch("id") } }.uniq).to match_array([ team.id, other_team.id ])
    expect(setup.team_options).to include(team, other_team)
  end

  it "keeps selected teams visible outside the current search and honors them over a legacy team id" do
    setup = described_class.new(team_id: other_team.id, team_ids: [ team.id.to_s ], team_query: other_team.mascot)
    expect(setup.team_options).to include(team, other_team)
    expect(setup.subjects).to contain_exactly(player)
    expect(setup.scope_label).to eq(team.name)
    expect(setup.scope_params).not_to have_key("team_id")
  end

  it "asks which team is in a division, offering teams from the league's other divisions" do
    conference = create(:conference, league: league)
    divisions = create_list(:division, 2, conference: conference)
    create(:membership, team: team, division: divisions.first)
    create(:membership, team: other_team, division: divisions.last)
    outsider = create(:team)
    create(:membership, team: outsider, division: create(:division, league: outsider.league, conference: nil))
    setup = described_class.new game_type: "guess_the_division", team_id: team.id
    expect(setup.available_count).to eq(1)
    question = setup.start!(ace).question
    expect(question).to include("subject_id" => team.id, "target_type" => "Team", "target_id" => team.id,
      "clues" => [ "#{league.short_name} · #{divisions.first.name}" ], "clue_keys" => [ "division/#{divisions.first.id}" ])
    expect(question.fetch("choices").map { |choice| choice.fetch("id") }).to contain_exactly(team.id, other_team.id)
  end

  it "rejects unsupported games, lengths, incompatible filters, and missing or duplicate drill teams" do
    [
      { game_type: "invented" }, { length: 11 }, { team_id: -1 },
      { sport_id: create(:sport).id, league_id: league.id },
      { team_ids: [ team.id, -1 ] }, { team_ids: [ team.id, team.id ] }
    ].each do |params|
      expect { described_class.new(params).start! ace }.to raise_error(ActiveModel::ValidationError)
    end
    expect(ace.game_rounds).to be_empty
  end

  it "includes conference-only teams in the conference scope" do
    conference = create(:conference, league: league)
    Membership.create!(team: team, conference: conference)

    setup = described_class.new(conference_id: conference.id)
    expect(setup.teams).to contain_exactly(team)
  end

  it "builds division questions in leagues without conferences" do
    divisions = create_list(:division, 2, league: league, conference: nil)
    Membership.create!(team: team, division: divisions.first)
    Membership.create!(team: other_team, division: divisions.last)
    setup = described_class.new(game_type: "guess_the_division", league_id: league.id)

    expect(setup.subjects).to contain_exactly(team, other_team)
    round = setup.start!(ace)
    expect(round.questions.flat_map { |question| question.fetch("clue_keys") }).to match_array(divisions.map { "division/#{it.id}" })
  end

  it "reports empty scopes without substituting unrelated questions" do
    expect { described_class.new(team_id: other_team.id).start! ace }.to raise_error(ActiveModel::ValidationError, /No playable questions/)
    expect { described_class.new(game_type: "guess_the_division").start! ace }.to raise_error(ActiveModel::ValidationError)
  end
  it "asks about teams inside a conference, including a team without a division" do
    conference = create(:conference, league: league)
    division = create(:division, conference: conference)
    create(:membership, team: team, division: division)
    create(:membership, team: other_team, conference: conference, division: nil)
    create(:player, team: create(:team, league: league))

    round = described_class.new(conference_id: conference.id).start!(ace)
    expect(round.questions.map { |question| question.fetch("subject_id") }).to eq([player.id])
    expect(round.questions.first.fetch("choices").pluck("id")).to match_array([team.id, other_team.id])
    expect(described_class.new(division_id: division.id).available_count).to eq(0)
    expect(described_class.new(division_id: division.id, game_type: "flash_cards").available_count).to eq(1)
  end

  it "includes a team from another sport in city quizzes and excludes teams outside the city" do
    city = create(:city)
    home = create(:stadium, city: city)
    team.update!(stadium: home)
    rival = create(:team, stadium: home, league: create(:league, sport: create(:sport)))
    create(:player, team: other_team)

    %w[player_team_match multiple_choice].each do |mode|
      round = described_class.new(city_id: city.id, game_type: mode).start!(ace)
      expect(round.questions.map { |question| question.fetch("subject_id") }).to eq([player.id])
      expect(round.questions.first.fetch("choices").pluck("id")).to match_array([team.id, rival.id])
    end
  end
end
