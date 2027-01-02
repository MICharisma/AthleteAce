# frozen_string_literal: true

require "active_support/testing/time_helpers"

seed "base"

corpus = AthleteAce::Lab::Corpus.new(seed: (ENV["SCENARIO_SEED"].presence || AthleteAce::Lab::Corpus::DEFAULT_SEED).to_i)
clock = Object.new.extend(ActiveSupport::Testing::TimeHelpers)
now = Time.current
fan = aces.fan_alpha
fans = [ fan, aces.fan_beta, aces.fan_gamma ]
teams = Team.clubs.where(id: Player.where.not(team_id: nil).select(:team_id)).includes(:league, :division).by_name.to_a
teams_by_league = teams.group_by(&:league).sort_by { |league, _| league.name }
browse_quests = []

approve = ->(record) do
  MixingBoard::Review.call(record: record, actor: aces.steward, action: "approve",
    revision: record.moderation_revision, status: record.moderation_status)
  record.reload
end

section :browse_quests do
  clock.travel_to(now - 30.days) do
    achievements_by_team = Hash.new do |known, team|
      known[team] = approve.call(Achievement.create!(name: "#{team.name} Introductions", target: team, roster_level: "introductory",
        description: "Place a few #{team.name} players with their team.", created_by: fans.first))
    end
    add_quest = ->(name, description, members) do
      browse_quests << quest = approve.call(Quest.create!(name: name, description: description, created_by: fans.first))
      members.each.with_index(1) do |team, position|
        approve.call(Highlight.create!(quest: quest, achievement: achievements_by_team[team], position: position, required: position <= 5, created_by: fans.first))
      end
    end

    teams.select(&:division).group_by(&:division).sort_by { |division, _| [ division.league.name, division.name ] }.each do |division, members|
      league = division.league.abbreviation
      add_quest.call("#{[ league, division.name ].compact.join(' ')} Roll Call", "Meet the players on every team in the division.", members)
    end
    teams_by_league.each do |league, members|
      add_quest.call("#{league.name} First Lap", "A first lap of the league, a few names from each team.", corpus.sample(members, 5))
    end
    teams.group_by(&:territory).select { |territory, members| territory.present? && members.map(&:league_id).uniq.size >= 4 }.sort.each do |territory, members|
      add_quest.call("#{territory} Home Teams", "One place, several sports. Learn who plays there.", members.uniq(&:league_id))
    end
  end
end

section :browse_feed do
  team_lines = [
    "Nobody in the building sat down for the last five minutes.",
    "The bench was louder than the crowd, and the crowd was loud.",
    "Took my daughter to her first game. She already has opinions about the lineup.",
    "Down early, calm about it, and ahead by the end. That is a good team.",
    "Drove four hours each way for this one and would do it again tomorrow.",
    "You can tell they like playing together. It shows in every loose ball.",
    "Third straight road win. Somebody check on the home fans, we miss you.",
    "My grandfather had these seats. Good to see them full again.",
    "The kids who came up this year are not waiting their turn.",
    "Lost by one and I still walked out proud.",
    "Best warmup playlist in the league and I will not be taking questions.",
    "Everyone who stayed through the rain got what they came for.",
    "That defense travels.",
    "Thank you to the crew that got the place ready after that storm.",
    "Watched with the whole block last night. Somebody brought a grill."
  ]
  player_lines = [
    "Does the quiet work, then does it again the next night.",
    "Signed every last thing the kids held out, and there was a long line.",
    "First one out for warmups every time I've been there.",
    "Welcome back. We missed watching you play.",
    "Made the hard one look easy and the easy one look fun.",
    "My whole fantasy season is a thank-you note to this one.",
    "You could hear the other bench groan. That good.",
    "Plays hurt, plays tired, plays well.",
    "Picked up a teammate after a mistake. That's the clip I'd save."
  ]
  roster_sizes = Player.joins(:team).group("teams.league_id").count
  major_leagues = teams_by_league.max_by(12) { |league, _| roster_sizes.fetch(league.id) }
  spotlight = major_leagues.flat_map { |_, members| corpus.sample(members, 8).each_with_index.to_a }
    .sort_by.with_index { |(_, round), index| [ round, index ] }.map(&:first)

  fans.each { |author| CreditAccount.for(author).apply!(source: author, kind: "lab_browse_credit", available_delta: 500_000) }

  posts = Array.new(48) do |index|
    team = spotlight[index % spotlight.length]
    about_player = index % 3 == 2
    target = about_player ? team.players.order(:id).first : team
    lines = about_player ? player_lines : team_lines
    author = fans[index % fans.length]

    clock.travel_to(now - 20.minutes - (index * 3.5).hours) do
      draft = author.shout_out_drafts.create!(target: target, message: lines[(about_player ? index / 3 : index - index / 3) % lines.length],
        blast: ShoutOuts.blasts[index % ShoutOuts.blasts.length], boom: ShoutOuts.booms[index % ShoutOuts.booms.length])
      approve.call(ShoutOutSubmission.call(draft: draft, revision: draft.lock_version, bid_cents: corpus.bid_cents, payment_method: "credit"))
    end
  end

  posts.each_with_index do |post, index|
    fans.first(index % 4).each { |reactor| ShoutOutReaction.create!(shout_out: post, reactor: reactor, kind: corpus.pick(ShoutOutReaction::KINDS.keys)) }
  end
  posts.each_slice(8).map(&:last).each do |post|
    booster = fans.find { |ace| ace != post.created_by }
    ShoutOutBoost.purchase!(post: post, booster: booster, amount_cents: 500, request_key: "lab-browse-boost-#{post.id}")
  end
end

section :browse_ratings_and_playbooks do
  spectrums = Array.new(5) do |index|
    spec = corpus.spectrum_spec(index)
    approve.call(Spectrum.create!(**spec, created_by: fans[index % fans.length]))
  end
  rated_players = Player.where(team: teams).order(:id).limit(200).to_a

  fans.each do |author|
    corpus.sample(rated_players, 8).each_with_index do |player, index|
      author.ratings.create!(spectrum: spectrums[index % spectrums.length], rated: player, value: corpus.rating_value, notes: index.even? ? corpus.rating_note : nil)
    end
    corpus.sample(teams, 6).each { |team| author.follows.create!(followable: team) }
  end

  6.times do |index|
    list = TierLists::List.create!(name: corpus.playbook_title(index), description: corpus.playbook_description, owner: fans[index % fans.length], privacy: :published)
    corpus.sample(rated_players, 6).each { |player| list.listed_items.create!(content: player, designation: player.name, privacy: :published) }
  end
end

section :browse_games do
  finished, started, untouched = browse_quests.first(3)
  clock.travel_to(now - 7.days) { [ finished, started, untouched ].compact.each { |quest| fan.adopt_quest(quest) } }

  play = ->(at, stop_after: nil, misses: true, **scope) do
    clock.travel_to(at) do
      setup = GameRoundSetup.new(length: 10, ace: fan, **scope)
      next unless setup.valid? && setup.available_count.positive?

      round = setup.start!(fan)
      (stop_after ? [ stop_after, round.length - 1 ].min : round.length).times do |position|
        clock.travel_to(at + (position * 6 + 4).seconds)
        missed = misses && position % 4 == 3
        round.answer!(at: position, choice_id: missed ? nil : RollCall::Question.new(round.question).correct_ids.sole)
        round.advance!(at: position)
      end
    end
  end

  finished.required_achievements.each_with_index { |achievement, index| play.call(now - (6 - index).days, misses: false, **achievement.practice_scope) }
  play.call(now - 3.hours, **started.required_achievements.first.practice_scope) if started

  league = (teams.find(&:division) || teams.first).league
  widest_sport = teams_by_league.map(&:first).group_by(&:sport).max_by { |_, leagues| leagues.size }.first
  [
    { game_type: "guess_the_division", league_id: league.id },
    { game_type: "guess_the_league", sport_id: widest_sport.id },
    { game_type: "on_the_team", team_id: teams.find { |team| team.league == league }.id },
    { game_type: "multiple_choice", league_id: league.id },
    { game_type: "name_ciphers", league_id: league.id }
  ].each_with_index { |scope, index| play.call(now - index.days - 90.minutes, **scope) }
  play.call(now - 10.minutes, stop_after: 4, league_id: league.id)
end
