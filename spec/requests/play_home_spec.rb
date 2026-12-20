require "rails_helper"

RSpec.describe "Play home and quests", type: :request do
  let(:ace) { create(:ace) }
  let(:team) { create(:team) }
  let!(:rival) { create(:team, league: team.league) }
  let!(:player) { create(:player, team: team) }

  it "welcomes the fan back to Play with the stadium and their practice controls" do
    sign_in ace
    get root_path
    expect(response).to redirect_to(strength_path)
    follow_redirect!
    home = response.parsed_body.at_css("main")
    expect(home.at_css("h1").text).to eq("Make names stick.")
    expect(home.at_css(".play-launch").text).to include(ace.public_name)
    expect(home.at_css("form[action='#{play_quick_path}'] button").text).to include("Quick round")
    expect(home.at_css("a[href='#{new_game_round_path}']").text).to include("Pick game & scope")
    expect(home.at_css("canvas")).to be_present
    expect(response.headers["Cache-Control"]).to include("no-store")
    expect(response.parsed_body.at_css("meta[name=turbo-cache-control]")["content"]).to eq("no-cache")
  end

  it "welcomes visitors without exposing another ace's activity" do
    round = GameRoundSetup.new(team_id: team.id).start! ace
    get strength_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Try one question", "sign in to save your progress")
    expect(response.body).not_to include(game_round_path(round), "play-scoreboard")
    expect(Nokogiri::HTML(response.body).at_css('[aria-label="Switch sides"] [data-side="play"]')["aria-current"]).to eq("page")
  end

  it "offers the same games on Play and in round setup" do
    get strength_path
    cards = response.parsed_body.css("a.play-game-card")
    games = GameRoundSetup::GAMES

    expect(cards.map { |card| [ card["href"], card.at_css("h3").text ] }).to match_array(
      games.map { |type, name| [ new_game_round_path(game_type: type), name ] }
    )

    get new_game_round_path
    options = response.parsed_body.css("label.round-game-option")
    expect(options.map { |option| [ option.at_css("input")["value"], option.at_css("strong").text ] }).to match_array(games.to_a)
  end

  it "shows only the current ace's rounds, activity and active quest progress" do
    create_list(:player, 9, team: team)
    own = GameRoundSetup.new(team_id: team.id).start! ace
    own.answer! at: 0, choice_id: team.id
    own.advance! at: 0
    own.pause!
    foreign = GameRoundSetup.new(team_id: team.id).start! create(:ace)
    foreign.answer! at: 0, choice_id: rival.id
    quest = create(:quest, name: "My roster challenge")
    create_list(:highlight, 2, quest: quest)
    create(:highlight, :optional, quest: quest)
    create(:goal, ace: ace, quest: quest, progress: 1, status: "in_progress")
    create(:goal, ace: ace, quest: create(:quest, name: "Finished challenge"), status: "completed")
    sign_in ace
    get strength_path
    expect(response.body).to include(game_round_path(own), "1 of 10 answered", "My roster challenge", "1 of 2 required achievements")
    expect(response.body).not_to include(game_round_path(foreign), "Finished challenge")
    meter = response.parsed_body.at_css(".round-continue progress")
    expect([ meter["value"], meter["max"] ]).to eq(%w[1 10])
    stats = Nokogiri::HTML(response.body).css(".play-scoreboard strong").map(&:text)
    expect(stats).to eq([ "100%", "1", "0" ])
  end

  it "requires sign-in and derives missed-name drills from the current ace instead of posted ids" do
    post play_drill_misses_path, params: { player_ids: [ player.id ], ace_id: ace.id }
    expect(response).to redirect_to(new_ace_session_path)
    create(:game_attempt, ace: ace, subject_entity: player, is_correct: false)
    intruder = create(:ace)
    sign_in intruder
    expect { post play_drill_misses_path, params: { ace_id: ace.id, player_ids: [ player.id ] } }.not_to change(GameRound, :count)
    expect(response).to redirect_to(strength_path)
    sign_out intruder
    sign_in ace
    get strength_path
    expect(response.body).to include("Missed 1×", "Drill these 1", "Rate who you met")
    post play_drill_misses_path, params: { player_ids: [ -1 ], game_type: "guess_the_division" }
    expect(response).to redirect_to(game_round_path(ace.game_rounds.last))
    expect(ace.game_rounds.last.questions.sole.fetch("subject_id")).to eq(player.id)
    get strength_path
    expect(response.body).to include(player_path(player, anchor: "player-ratings-title"))
  end

  it "keeps existing scoped strength links pointed at round setup" do
    get strength_path, params: { team_id: team.id, length: 20 }
    expect(response).to redirect_to(new_game_round_path(team_id: team.id, length: 20))
  end

  it "shows required progress separately from optional achievements and scopes practice" do
    rival = create(:team, league: team.league)
    create_list(:player, 3, team: team)
    create_list(:player, 3, team: rival)
    quest = create(:quest)
    achievement = create(:achievement, target: team, name: "Learn this roster")
    create(:highlight, quest: quest, achievement: achievement)
    create(:highlight, :optional, quest: quest)
    goal = create(:goal, ace: ace, quest: quest, progress: 5)
    sign_in ace
    get quest_path(quest)
    doc = Nokogiri::HTML(response.body)
    expect(response.body).to include(goal_path(goal), "Continue Quest")
    session = doc.at_css(".quest-session")
    expect(session.css(".quest-session-length").map(&:text)).to eq(%w[10 20 30])
    expect(session.at_css('.quest-session-length[aria-pressed="true"]').text).to eq("10")
    practice = doc.at_css('a[aria-label="Practice Learn this roster"]')
    expect(practice["href"]).to start_with(flash_cards_path)
    expect(Rack::Utils.parse_nested_query(URI.parse(practice["href"]).query)).to include(
      "team_id" => team.id.to_s, "include_inactive" => "true", "delay" => "5", "length" => "10"
    )
    arena = doc.at_css('a[aria-label="Arena for Learn this roster"]')
    expect(Rack::Utils.parse_nested_query(URI.parse(arena["href"]).query)).to include(
      "team_id" => team.id.to_s, "include_inactive" => "true", "length" => "10"
    )
    test_form = doc.css("form").find { |form| form.at_css('button[aria-label="Test Learn this roster"]') }
    expect(test_form).to be_present
    expect(test_form.at_css('input[name="game_type"]')["value"]).to eq("on_the_team")
    expect(test_form.at_css('input[name="team_id"]')["value"]).to eq(team.id.to_s)
    expect(test_form.at_css('input[name="length"]')["value"]).to eq("10")
    expect(response.body).not_to include("Created by")
    expect(goal.reload.progress).to eq(5)
    sign_out ace
    get quest_path(quest)
    expect(response.body).to include("Sign in to begin")
  end

  it "uses the adopted roster scope for the next quest on the home page" do
    quest = create(:quest)
    achievement = create(:achievement, target: team, name: "Learn the saved roster")
    create(:highlight, quest: quest, achievement: achievement)
    goal = create(:goal, ace: ace, quest: quest)
    season_id = SecureRandom.uuid_v7
    goal.goal_achievements.find_by!(achievement: achievement).update!(practice_scope: { team_id: team.id, season_id: season_id, include_inactive: true })
    sign_in ace

    get strength_path

    link = Nokogiri::HTML(response.body).css("a").find { |node| node.text == "Play next: Learn the saved roster" }
    expect(link).to be_present
    expect(Rack::Utils.parse_nested_query(URI.parse(link["href"]).query)).to include("team_id" => team.id.to_s, "season_id" => season_id)
  end

  it "renders a useful empty quest list" do
    get quests_path
    expect(response.body).to include("No quests yet", new_game_round_path)
  end

  it "links quest titles, describes achievements on hover, and hides zero participant counts" do
    empty_quest = create(:quest, name: "Solo Challenge", description: "Start from scratch.")
    required = create(:achievement, name: "Learn the roster", target: team, roster_level: "fluency")
    optional = create(:achievement, name: "Bonus history", description: "Know the classic eras.")
    create(:highlight, quest: empty_quest, achievement: required, required: true)
    create(:highlight, quest: empty_quest, achievement: optional, required: false)

    active_quest = create(:quest, name: "Crowded Challenge", description: "Already underway.")
    create(:goal, ace: ace, quest: active_quest)

    get quests_path
    doc = response.parsed_body

    solo_card = doc.at_css("#quest_#{empty_quest.id}")
    expect(solo_card.at_css("h2 a.quest-card-link")["href"]).to eq(quest_path(empty_quest))
    expect(solo_card.at_css("h2 a.quest-card-link .quest-card-title").text).to eq("Solo Challenge")
    expect(solo_card.at_css("h2 a.quest-card-link svg.quest-card-arrow")).to be_present
    expect(solo_card.css("a").map(&:text)).not_to include("View quest")
    expect(solo_card.at_css(".quest-participants-badge")).to be_nil
    expect(solo_card.at_css(".quest-card-meta")).to be_nil
    expect(solo_card.at_css(".page-actions")).to be_nil

    badge = solo_card.at_css(".quest-achievements-badge")
    expect(badge.text.strip).to eq("1")
    expect(badge["aria-label"]).to eq("1 required achievement")
    expect(badge.at_css("svg.quest-achievements-icon")).to be_present

    tooltip = solo_card.at_css("##{badge['aria-describedby']}[role='tooltip']")
    expect(tooltip.text).to include("1 required achievement", "Learn the roster", "Roster fluency",
      "1 optional achievement", "Bonus history", "Know the classic eras.")

    crowded_card = doc.at_css("#quest_#{active_quest.id}")
    expect(crowded_card.at_css(".quest-participants-badge").text).to include("1 participant")
    expect(crowded_card.at_css(".quest-achievements-badge").text.strip).to eq("0")
    expect(crowded_card.at_css(".quest-achievements-tooltip").text).to include("No required achievements yet")
  end
end
