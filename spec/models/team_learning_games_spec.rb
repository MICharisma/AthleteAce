require "rails_helper"

RSpec.describe "Team learning games" do
  let(:ace) { create(:ace) }
  let(:baseball) { create(:sport, name: "Baseball") }
  let(:mlb) { create(:league, sport: baseball, name: "Major League Baseball", abbreviation: "MLB") }
  let(:npb) { create(:league, sport: baseball, name: "Nippon Professional Baseball", abbreviation: "NPB") }
  let(:basketball) { create(:sport, name: "Basketball") }
  let(:nba) { create(:league, sport: basketball, name: "National Basketball Association", abbreviation: "NBA") }
  let!(:yankees) { create(:team, league: mlb, territory: "New York", mascot: "Yankees") }
  let!(:giants) { create(:team, league: npb, territory: "Yomiuri", mascot: "Giants") }
  let!(:knicks) { create(:team, league: nba, territory: "New York", mascot: "Knicks") }

  it "asks which selected team is in a league, offering teams from other leagues in its sport" do
    setup = GameRoundSetup.new(game_type: "guess_the_league", team_id: yankees.id, length: 20)
    expect(setup.available_count).to eq(1)
    round = setup.start!(ace)
    expect(round.length).to eq(1)
    expect(round.scope).to include("team_id" => yankees.id, "length" => 20)
    expect(round.question).to include("subject_type" => "Team", "subject_id" => yankees.id, "team_id" => yankees.id,
      "target_type" => "Team", "target_id" => yankees.id, "clues" => [ mlb.name ], "clue_keys" => [ "league/#{mlb.id}" ])
    expect(round.question.fetch("choices").map { |choice| choice.fetch("id") }).to contain_exactly(yankees.id, giants.id)
  end

  it "offers teams outside the question scope without asking about them" do
    round = GameRoundSetup.new(game_type: "guess_the_sport", sport_id: baseball.id).start!(ace)
    expect(round.length).to eq(2)
    expect(round.questions.map { |question| question.fetch("subject_id") }).to contain_exactly(yankees.id, giants.id)
    round.questions.each do |question|
      expect(question.fetch("clues")).to eq([ "Baseball" ])
      expect(question.fetch("choices").map { |choice| choice.fetch("id") }).to contain_exactly(question.fetch("subject_id"), knicks.id)
    end
  end

  it "does not require players or divisions and preserves snapshots after a team changes leagues" do
    round = GameRoundSetup.new(game_type: "guess_the_league", team_id: yankees.id).start!(ace)
    question = round.question
    yankees.update!(league: npb)
    round.answer!(at: 0, choice_id: yankees.id)
    expect(round.current_attempt).to be_correct
    expect(round.reload.question).to eq(question)
    expect(round.current_attempt.target_entity).to eq(yankees)
    expect(GameHistory.new(ace: ace, team: yankees).attempts).to contain_exactly(round.current_attempt)
  end

  it "honors group progress and explicit player filters using their current teams" do
    judge = create(:player, team: yankees, first_name: "Aaron", last_name: "Judge", active: false)
    group = PlayerGroup.create!(name: "New York favorites", players: [ judge ])
    setup = GameRoundSetup.new(game_type: "guess_the_sport", player_group_id: group.id, ace: ace)
    expect(setup.subjects).to contain_exactly(yankees)
    expect(GameRoundSetup.new(game_type: "guess_the_league", player_ids: [ judge.id ]).subjects).to contain_exactly(yankees)
    expect(GameRoundSetup.new(game_type: "guess_the_sport", player_id: judge.id).subjects).to contain_exactly(yankees)
    create(:game_attempt, ace: ace, subject_entity: judge, target_entity: yankees)
    remaining = GameRoundSetup.new(game_type: "guess_the_sport", player_group_id: group.id, practice_filter: "remaining", ace: ace)
    expect(remaining.available_count).to eq(0)
  end

  it "refuses a league or sport no other team can be confused with" do
    create(:league, sport: basketball, name: "Women's National Basketball Association")
    expect(GameRoundSetup.new(game_type: "guess_the_league", team_id: knicks.id).available_count).to eq(0)
    expect { GameRoundSetup.new(game_type: "guess_the_league", team_id: knicks.id).start!(ace) }
      .to raise_error(ActiveModel::ValidationError, /No playable questions/)
    knicks.destroy!
    create(:sport, name: "Hockey")
    expect(GameRoundSetup.new(game_type: "guess_the_sport").available_count).to eq(0)
  end

  it "offers a name once and never a team whose context reads the same as the answer's" do
    create(:team, league: npb, territory: "New York", mascot: "Yankees")
    create(:team, league: create(:league, sport: create(:sport, name: " baseball ")))
    league_round = GameRoundSetup.new(game_type: "guess_the_league", team_id: yankees.id).start!(ace)
    expect(league_round.question.fetch("clues")).to eq([ mlb.name ])
    expect(league_round.question.fetch("choices").map { |choice| choice.fetch("id") }).to contain_exactly(yankees.id, giants.id)
    sport_round = GameRoundSetup.new(game_type: "guess_the_sport", team_id: yankees.id).start!(ace)
    expect(sport_round.question.fetch("choices").map { |choice| choice.fetch("id") }).to contain_exactly(yankees.id, knicks.id)
  end

  it "limits a round to its requested size with unique subjects and four choices" do
    7.times do |index|
      league = create(:league, sport: baseball, name: "Regional League #{index + 1}")
      create(:team, league: league)
    end
    create_list(:team, 5, league: mlb)
    round = GameRoundSetup.new(game_type: "guess_the_league", sport_id: baseball.id).start!(ace)
    expect(round.length).to eq(10)
    expect(round.questions.map { |question| question.fetch("subject_id") }.uniq.size).to eq(10)
    round.questions.each do |question|
      ids = question.fetch("choices").map { |choice| choice.fetch("id") }
      expect(ids.size).to eq(4)
      expect(ids.uniq).to eq(ids)
      expect(ids).to include(question.fetch("target_id"))
    end
  end

  %w[guess_the_league guess_the_sport].each do |mode|
    it "reuses #{mode} misses in due reviews and skips deleted choices" do
      original = GameRoundSetup.new(game_type: mode, team_id: yankees.id).start!(ace)
      original.answer!(at: 0, choice_id: nil)
      ace.practice_reviews.update_all(due_at: 1.minute.ago)
      review = GameRoundSetup.new(game_type: "phased_repetition").start!(ace)
      expect(review.question).to include("game_type" => mode, "clues" => original.question.fetch("clues"))
      review.answer!(at: 0, choice_id: review.question.fetch("target_id"))
      expect(review.current_attempt).to be_correct
      review.advance!(at: 0)
      expect(review).to be_completed
      ace.practice_reviews.update_all(due_at: 1.minute.ago)
      if mode == "guess_the_league"
        giants.destroy!
        npb.destroy!
      else
        knicks.destroy!
        nba.destroy!
        basketball.destroy!
      end
      expect(GameRoundSetup.new(game_type: "phased_repetition").available_count).to eq(0)
    end
  end
end
