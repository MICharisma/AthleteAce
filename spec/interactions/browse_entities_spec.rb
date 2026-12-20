require "rails_helper"

RSpec.describe "Browse entity navigation" do
  it "shows the dimension picker only while the team ratings tab is visible" do
    team = create :team
    create :familiarity
    visit team_path(team)
    within('[aria-label="Team sections"]') { click_link "Ratings" }
    expect(page).to have_css("#spectrum-picker", count: 1)
    within('[aria-label="Team sections"]') { click_link "Wall" }
    expect(page).to have_no_css("#spectrum-picker")
  end

  it "restores the team search and stops loading when going back to the unfiltered list" do
    create :team, territory: "Oakland"
    create :team, territory: "Chicago"
    visit teams_path
    find(".team-filters-toggle").click
    fill_in "Name contains", with: "Oakland"
    click_button "Apply Filters"
    expect(page).to have_css(".team-record", count: 1)
    go_back
    expect(page).to have_css(".team-record", count: 2)
    expect(page).to have_no_css("#teams_index_results[busy]")
    expect(page).to have_field("Name contains", with: "")
    go_forward
    expect(page).to have_field("Name contains", with: "Oakland")
    expect(page).to have_css(".team-record", count: 1)
  end

  it "applies a league selection immediately and keeps it while sorting by city" do
    league = create :league, name: "Pacific League"
    team = create :team, league: league
    create :team
    visit teams_path
    find(".team-filters-toggle").click
    select league.name, from: "q_league_id_eq"
    expect(page).to have_css(".team-record", count: 1)
    click_link "City"
    expect(page).to have_select("q_league_id_eq", selected: league.name)
    expect(page).to have_css(".team-record", count: 1, text: team.name)
  end

  it "keeps the team masthead in place while fans switch sections and follow a player" do
    player = create :player
    visit team_path(player.team)
    evaluate_script "document.querySelector('.team-masthead').dataset.open = 'true'"
    within('[aria-label="Team sections"]') { click_link "Roster" }
    expect(page).to have_current_path(team_path(player.team, tab: "roster"))
    expect(page).to have_css('.team-masthead[data-open="true"]')
    click_link player.name
    expect(page).to have_current_path(player_path(player))
  end

  it "filters and sorts teams within a league without replacing the navigation" do
    league = create :league
    team = create :team, league: league, territory: "Oakland", mascot: "Herons"
    create :team, league: league, territory: "Chicago", mascot: "Cubs"
    create :team, territory: "Oakland", mascot: "Stars"
    visit league_teams_path(league)
    evaluate_script "document.querySelector('main').dataset.open = 'true'"
    find(".team-filters-toggle").click
    fill_in "Name contains", with: "Oakland"
    click_button "Apply Filters"
    expect(page).to have_css(".team-record", count: 1)
    click_link "Mascot"
    expect(page).to have_field("Name contains", with: "Oakland")
    expect(page).to have_css(".team-record", count: 1, text: team.name)
    expect(page).to have_title("Teams · Athlete Ace")
    expect(page).to have_css('main[data-open="true"]')
  end

  it "follows scoped links from a sport through a league to a team and stays on the play side" do
    league = create :league, name: "Pacific Basketball League", sport: create(:sport, name: "Basketball")
    team = create :team, league: league, territory: "Oakland", mascot: "Herons"
    create_list :player, 2, team: team
    visit sport_path(league.sport, side: "play")
    click_link league.name
    expect(page).to have_css("main h1", text: league.name, count: 1)
    expect(page).to have_css('body[data-side="play"]')
    click_link "View all teams"
    expect(page).to have_current_path(league_teams_path(league))
    click_link team.name
    expect(page).to have_css('body[data-side="play"]')
    expect(page).to have_content(league.name)
  end
end
