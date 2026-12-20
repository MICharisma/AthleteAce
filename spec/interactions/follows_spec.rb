require "rails_helper"

RSpec.describe "Following from entity pages" do
  let(:ace) { create(:ace) }
  let(:team) { create(:team, territory: "New York", mascot: "Knicks", abbreviation: "NYK") }
  let!(:player) { create(:player, team: team, first_name: "Jalen", last_name: "Brunson") }

  before do
    create(:player, team: create(:team, league: team.league))
    sign_in ace
  end

  it "follows a team without leaving its page" do
    path = team_path(team)
    visit path
    find("#action_bar_team_#{team.id} summary").click
    within("#action_bar_team_#{team.id}") { click_button "Follow" }
    expect(page).to have_css("#action_bar_team_#{team.id}:not([open]) .engagements-radial-indicator--follow.is-active")
    expect(page).to have_current_path(path)
    expect(ace.follows.where(followable: team)).to exist
  end

  it "toggles following a player in place" do
    visit player_path(player)
    find("#action_bar_player_#{player.id} summary").click
    within("#action_bar_player_#{player.id}") { click_button "Follow" }
    expect(page).to have_css("#action_bar_player_#{player.id}:not([open]) .engagements-radial-indicator--follow.is-active")

    find("#action_bar_player_#{player.id} summary").click
    within("#action_bar_player_#{player.id}") { click_button "Following" }
    expect(page).to have_css("#action_bar_player_#{player.id}:not([open]) .engagements-radial-indicator--follow:not(.is-active)")
    expect(ace.follows.where(followable: player)).to be_empty
  end

  it "engages from a compact widget on a player index card" do
    path = players_path
    visit path
    within("#player_#{player.id}") do
      expect(page).to have_css(".entity-curation-bar--compact #action_bar_player_#{player.id}")
      find("#action_bar_player_#{player.id} summary").click
      within("#action_bar_player_#{player.id}") { click_button "Follow" }
      expect(page).to have_css("#action_bar_player_#{player.id}:not([open]) .engagements-radial-indicator--follow.is-active")
    end
    expect(page).to have_current_path(path)
  end

  it "lists follows on the profile and unfollows from there" do
    ace.follows.create!(followable: team)
    follow = ace.follows.create!(followable: player)
    visit profile_path
    expect(page).to have_css("#profile-following-title", text: /Following/i)
    expect(page).to have_content(team.name)
    within("#follow_#{follow.id}") { click_button "Following" }
    expect(page).to have_no_link(player.name)
    expect(ace.follows.where(followable: player)).to be_empty
  end

  it "builds a Quick round from a followed team" do
    ace.follows.create!(followable: team)
    visit strength_path
    within("main") { click_button "Quick round" }
    expect(page).to have_css(".round-game-progress", text: "1 / 1")
    expect(ace.game_rounds.last.question.fetch("subject_id")).to eq(player.id)
  end

  it "returns to the preceding profile page when the final follow on a page goes" do
    6.times { ace.follows.create!(followable: create(:team)) }
    visit profile_path(page: 2)
    execute_script "document.querySelector('.account-card').dataset.mounted = 'yes'"
    click_button "Following"

    expect(page).to have_css(".following-list li", count: 5)
    expect(page).to have_css(".account-card[data-mounted=yes]")
    expect(page).to have_no_css("nav.pagy")
    expect(page).to have_current_path(profile_path)
    expect(ace.follows.count).to eq(5)
  end

  it "shows the empty state after unfollowing the last player in place" do
    ace.follows.create!(followable: player)
    visit profile_path
    execute_script "document.querySelector('.account-card').dataset.mounted = 'yes'"
    click_button "Following"

    expect(page).to have_link("Browse teams and players")
    expect(page).to have_css(".account-card[data-mounted=yes]")
    expect(ace.follows.reload).to be_empty
  end
end
