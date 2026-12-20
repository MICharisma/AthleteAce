require "rails_helper"

RSpec.describe "Browse entity pages", type: :request do
  let(:sport) { create :sport, name: "Basketball" }
  let(:country) { create :country, name: "United States" }
  let(:state) { create :state, country: country, name: "California" }
  let(:city) { create :city, state: state, name: "Oakland" }
  let(:stadium) { create :stadium, city: city, name: "Harbor Arena", capacity: 18000, address: "700 Harbor Way" }
  let(:league) { create :league, sport: sport, jurisdiction: country, name: "Pacific Basketball League" }
  let(:conference) { create :conference, league: league }
  let(:division) { create :division, conference: conference }
  let(:team) { create :team, league: league, stadium: stadium, territory: "Oakland", mascot: "Herons" }
  let(:season) { create :season, league: league, champion: team }
  let(:campaign) { Campaign.create! team: team, season: season }

  def document
    Nokogiri::HTML(response.body)
  end

  it "counts each kind of league link once for the directory and reuses the team totals for quizzes" do
    other = create :league, sport: sport
    create_list :player, 2, team: team
    reads = []
    record_query = ->(*, payload) { reads << payload[:sql] if payload[:sql].match?(/SELECT (?:COUNT|1 AS one).*?"teams"/i) }
    ActiveSupport::Notifications.subscribed(record_query, "sql.active_record") { get leagues_path }

    row = document.at_css("#league_#{league.id}")
    expect(row.at_css(".players a").text).to eq("2 players")
    expect(row.at_css(".teams a").text).to eq("1 team")
    expect(row.at_css(".quiz-button")).to be_present
    expect(document.at_css("#league_#{other.id} .teams, #league_#{other.id} .quiz-button")).to be_nil
    expect(reads.count { it.include?('COUNT') && it.include?('"players"') }).to eq(1)
    expect(reads.grep(/SELECT 1 AS one/)).to be_empty
  end

  it "loads positions, portraits and visible rating summaries once for the page of players" do
    ace = create :ace
    first, second, third = create_list :player, 3, team: team
    create :position_assignment, subject: first, primary: true
    skill = create :skill
    create :rating, ace: ace, rated: first, spectrum: skill, value: 80
    create :rating, rated: first, spectrum: skill, value: 40
    create :rating, rated: second, spectrum: skill, value: 90, archived: true
    create :rating, rated: third, spectrum: create(:spectrum, moderation_status: "pending", created_by: create(:ace))
    sign_in ace

    reads = Hash.new(0)
    record_query = ->(*, payload) { reads[payload[:sql][/FROM "(\w+)"/, 1]] += 1 }
    ActiveSupport::Notifications.subscribed(record_query, "sql.active_record") do
      get players_path, params: { spectrum_ids: [skill.id] }
    end

    row = document.at_css("#player_#{first.id}")
    expect(row.at_css(".record-tag").text).to eq(first.primary_position.name)
    expect(row.at_css(".rating-slider-input")["value"]).to eq("80")
    expect(row.at_css(".record-stats-count").text).to eq("2 ratings")
    expect(row.at_css(".average-marker")["title"]).to start_with("Aces average 60")
    [second, third].each do |player|
      expect(document.at_css("#player_#{player.id} .record-stats").text).to eq("No ratings yet")
    end
    expect(reads.values_at("captures", "position_assignments", "roster_entries", "appearances", "ratings")).to eq([1, 1, 1, 1, 2])
  end

  it "uses selected stored logos for league teams and keeps legacy URLs as a fallback" do
    team.update! logo_url: "https://example.com/old-logo.png"
    legacy = create :team, league: league, logo_url: "https://example.com/legacy-logo.png"
    logo = Logo.create! owner: team, name: "Herons mark"
    asset = AssetRepresentation.create! subject: logo, entity_code: "HERONS-LOGO-PNG", file_format: "png", view: "default",
      canonical_path: "media/herons.png", content_type: "image/png", byte_size: 1, sha256: "a" * 64
    asset.file.attach io: StringIO.new("x"), filename: "herons.png", content_type: "image/png", identify: false
    team.update! primary_logo: logo
    get league_path(league)
    teams = document.at_css ".related-section.teams"
    expect(teams.at_css("#team_#{team.id} .lazy-logo-container")["data-lazy-logo-url-value"]).to include "herons.png"
    expect(teams.at_css("#team_#{legacy.id} .lazy-logo-container")["data-lazy-logo-url-value"]).to eq legacy.logo_url
    expect(teams.at_css("#team_#{team.id}")["href"]).to eq team_path(team)
    expect(teams.text).to include team.name, legacy.name
  ensure
    asset&.file&.purge
  end

  it "renders each remaining sports, place and time detail with one title and working related links" do
    membership = create :membership, team: team, division: division
    player = create :player, team: team, birth_city: city
    campaign
    [ sport, league, conference, division, country, state, city, stadium, season.year, season, campaign, membership ].each do |record|
      get polymorphic_path(record), params: { side: "play" }
      expect(response).to have_http_status(:ok), "failed #{record.class} detail"
      expect(document.css("main h1").size).to eq(1), "expected one title on #{record.class} detail"
      expect(document.at_css("body")["data-side"]).to eq("play")
      expect(document.css("main a").map { |link| link["href"] }).not_to include(nil, "#")
    end
    get city_path(city)
    expect(document.text).to include("18,000 capacity", "700 Harbor Way", "Players born here", player.name)
    expect(document.css("a").map { |link| link["href"] }).to include(city_teams_path(city), city_stadiums_path(city))
    get year_path(season.year)
    expect(document.css("a").map { |link| link["href"] }).to include(season_path(season))
    expect(document.text).not_to include("This section will be expanded")
  end

  it "shows a bounded player preview with the full count and the scoped complete directory" do
    create_list :player, 13, team: team
    outsider = create :player
    get league_path(league)
    section = document.at_css(".related-section.players")
    expect(section.text).to include("13 players")
    expect(section.css(".related-record").size).to eq(12)
    expect(section.at_css(".tool-button")["href"]).to eq(league_players_path(league))
    expect(section.text).not_to include(outsider.name)
    get league_players_path(league), params: { per_page: 5, sort: "alphabetical asc" }
    expect(response).to have_http_status(:ok)
    expect(document.css(".player-record").size).to eq(5)
    expect(document.css(".player-record").map { |row| row["id"] }).not_to include("player_#{outsider.id}")
    next_link = document.css("nav.pagy a[href]").find { |link| link["href"].include?("page=2") }
    expect(next_link).to be_present
    get next_link["href"]
    expect(response).to have_http_status(:ok)
    expect(document.css(".player-record").size).to eq(5)
    expect(document.at_css("body")["data-side"]).to eq("feed")
  end

  it "keeps nested league breadcrumbs and does not duplicate the title" do
    get sport_league_path(sport, league)
    expect(response).to have_http_status(:ok)
    expect(document.css("main h1").size).to eq(1)
    expect(document.css('nav[aria-label="Breadcrumb"] a').map { |link| link["href"] }).to eq([ sport_path(sport) ])
  end

  it "filters a season's competitions without mixing in games or other seasons" do
    competition = Contest.create! name: "Pacific playoffs", season: season, context: league, kind: "playoffs"
    other_season = create :season
    other = Contest.create! name: "Atlantic playoffs", season: other_season, context: other_season.league, kind: "playoffs"
    game = Game.create! name: "Pacific final", season: season, context: league
    get season_path(season)
    section = document.at_css(".related-section.contests")
    expect(section.text).to include(competition.name)
    expect(section.text).not_to include(game.name, other.name)
    get section.at_css(".tool-button")["href"]
    expect(response).to have_http_status(:ok)
    expect(document.css(".contest-item").map(&:text).join).to include(competition.name)
    expect(document.css(".contest-item").map(&:text).join).not_to include(game.name, other.name)
  end

  it "keeps the season and its champion as separate links" do
    season
    get seasons_path
    card = document.at_css(".season-item")
    expect(card.at_css("a.season-link")["href"]).to eq(season_path(season))
    expect(card.at_css(".season-champion-link")["href"]).to eq(team_path(team))
    expect(card.at_css(".season-link .season-champion-bank")).to be_nil
  end

  it "retains organization staff, dated affiliation history, external links and details" do
    organization = create :organization, name: "Pacific Sports Group"
    affiliation = create :organization_affiliation, organization: organization, team: team, details: { source: "Club archive" }
    figure = create :figure, name: "Avery Morgan"
    create :staff_tenure, figure: figure, organization: organization, role: :coach, title: "Head coach"
    get organization_path(organization)
    expect(response).to have_http_status(:ok)
    expect(document.css("main h1").map(&:text)).to eq([ organization.name ])
    expect(document.text).to include("Current Teams", "Affiliation History", figure.name, "Head coach", "Present")
    expect(document.css("a").map { |link| link["href"] }).to include(figure_path(figure), organization_affiliation_path(affiliation), team_path(team), organization.url)
    get organization_affiliation_path(affiliation)
    expect(document.text).to include("Club archive", league.name, sport.name)
    expect(document.at_css("pre.browse-json")).to be_present
  end

  it "renders empty catalogs and missing metadata without dead sections" do
    [ organizations_path, organization_affiliations_path, memberships_path, federations_path, campaigns_path, contracts_path, activations_path, contests_path, games_path, seasons_path, years_path, achievements_path, spectrums_path ].each do |path|
      get path
      expect(response).to have_http_status(:ok), path
      expect(document.css("main h1").size).to eq(1), path
      expect(document.text).to include("No "), path
    end
    get stadium_path(stadium.tap { |venue| venue.update! capacity: nil, address: nil })
    expect(document.text).to include("Not recorded", "No teams recorded.", "No players recorded.")
    get season_path(season)
    expect(document.text).to include("No dates recorded.")
  end

  it "preserves content moderation visibility and admin-only editing" do
    achievement = create :achievement, name: "Read the defense"
    spectrum = create :spectrum, name: "Composure"
    pending = create :spectrum, name: "Private draft", created_by: create(:ace)
    get spectrums_path
    expect(document.text).to include(spectrum.name)
    expect(document.text).not_to include(pending.name, "New Spectrum")
    get spectrum_path(spectrum)
    expect(document.css("main h1").map(&:text)).to eq([ spectrum.name ])
    expect(document.css("main a").map { |link| link["href"] }).not_to include(edit_spectrum_path(spectrum))
    get achievement_path(achievement)
    expect(document.css("main a").map { |link| link["href"] }).not_to include(edit_achievement_path(achievement))
    sign_in create(:ace, :admin)
    get spectrum_path(spectrum), params: { side: "admin" }
    expect(document.at_css("body")["data-side"]).to eq("admin")
    expect(document.css("main a").map { |link| link["href"] }).to include(edit_spectrum_path(spectrum))
  end
end
