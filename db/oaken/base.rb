# frozen_string_literal: true

require Rails.root.join("lib/athlete_ace/lab/corpus")

seed_value = (ENV["SCENARIO_SEED"].presence || AthleteAce::Lab::Corpus::DEFAULT_SEED).to_i
corpus = AthleteAce::Lab::Corpus.new(seed: seed_value)

section :catalog do
  if Player.count < 6 || Team.count < 4
    usa = Country.find_or_create_by!(abbreviation: "US") { |country| country.name = "United States" }
    basketball = Sport.find_or_create_by!(name: "Basketball")
    nba = League.find_or_create_by!(abbreviation: "NBA") do |league|
      league.name = "National Basketball Association"
      league.sport = basketball
      league.jurisdiction = usa
    end

    [
      [ "Boston", "Celtics", "BOS" ],
      [ "Denver", "Nuggets", "DEN" ],
      [ "New York", "Knicks", "NYK" ],
      [ "Oklahoma City", "Thunder", "OKC" ]
    ].each do |territory, mascot, abbreviation|
      Team.find_or_create_by!(abbreviation: abbreviation, league: nba) do |team|
        team.territory = territory
        team.mascot = mascot
      end
    end

    team_list = Team.order(:id).limit(4).to_a
    [
      [ "Derrick", "White" ],
      [ "Aaron", "Gordon" ],
      [ "Jalen", "Brunson" ],
      [ "Jalen", "Williams" ],
      [ "Alex", "Caruso" ],
      [ "Jrue", "Holiday" ]
    ].each_with_index do |(first_name, last_name), index|
      Player.joins(:figure).find_by(figures: { first_name: first_name, last_name: last_name }) ||
        Player.create!(first_name: first_name, last_name: last_name, team: team_list[index % team_list.length])
    end
  end
end

section :actors do
  reviewer = Ace.where("email ILIKE ?", "wayswemage@gmail%").first ||
    Ace.create!(
      email: "wayswemage@gmail.com",
      password: "LabPassword!2026",
      password_confirmation: "LabPassword!2026",
      username: "athleteace_steward",
      display_name: "AthleteAce Steward",
      confirmed_at: Time.current,
      moderator: true,
      admin: true
    )
  reviewer.update!(moderator: true, admin: true) unless reviewer.moderator? && reviewer.admin?
  aces.label reviewer: reviewer

  steward = Ace.find_by(email: "lab.steward@example.test") ||
    Ace.create!(
      email: "lab.steward@example.test",
      password: "LabPassword!2026",
      password_confirmation: "LabPassword!2026",
      username: "lab_steward",
      display_name: "Lab Steward",
      confirmed_at: Time.current,
      moderator: true
    )
  steward.update!(moderator: true) unless steward.moderator?
  aces.label steward: steward

  fan_specs = [
    { label: :fan_alpha, email: "lab.fan1@example.test", username: corpus.handle("a"), display_name: corpus.display_name(0) },
    { label: :fan_beta, email: "lab.fan2@example.test", username: corpus.handle("b"), display_name: corpus.display_name(3) },
    { label: :fan_gamma, email: "lab.fan3@example.test", username: corpus.handle("c"), display_name: corpus.display_name(6) }
  ]

  fan_specs.each do |spec|
    ace = Ace.find_by(email: spec[:email]) ||
      Ace.create!(
        email: spec[:email],
        password: "LabPassword!2026",
        password_confirmation: "LabPassword!2026",
        username: spec[:username],
        display_name: spec[:display_name],
        confirmed_at: Time.current
      )
    aces.label spec[:label] => ace
  end
end
