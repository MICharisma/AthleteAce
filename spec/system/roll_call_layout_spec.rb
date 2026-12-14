require "rails_helper"

RSpec.describe "Roll Call layout", type: :system do
  it "adapts the guide, team grid and Connections answers to the viewport" do
    league = create(:league)
    yankees = create(:team, territory: "New York", mascot: "Yankees", league: league)
    sox = create(:team, territory: "Boston", mascot: "Red Sox", league: league)
    ["Aaron Judge", "Gerrit Cole", "Giancarlo Stanton", "Anthony Volpe"].each_with_index do |name, index|
      create(:player, team: yankees, first_name: name.split.first, last_name: name.split.last, active: true, birthdate: Date.new(1990 + index, 4, 8))
    end
    create(:player, team: sox, first_name: "Rafael", last_name: "Devers", active: true)
    sign_in create(:ace)
    page.driver.browser.execute_cdp "Emulation.setDeviceMetricsOverride", width: 1200, height: 860, deviceScaleFactor: 1, mobile: false
    visit new_game_round_path(game_type: "connections", league_id: league.id)
    expect(page).to have_css(".round-team-option", count: 2)
    first(".round-team-option input").send_keys :arrow_right
    expect(all(".round-team-option input").last).to match_css(":focus")
    phone_viewport
    click_button "How to play"
    expect(page).to have_css("#round-guide[open]")
    expect_no_horizontal_overflow
    click_button "Close", exact: true
    expect(page).to have_no_css("#round-guide[open]")
    click_button "Start round"
    expect(page).to have_css(".roll-clue", count: 2)

    expect_no_horizontal_overflow
    first(".round-choice").send_keys :arrow_right
    expect(all(".round-choice")[1]).to match_css(":focus")
    find(".round-choice:focus").send_keys :enter
    expect(page).to have_css(".round-feedback")
    next_bottom = page.evaluate_script("document.querySelector('.round-next').getBoundingClientRect().bottom")
    nav_top = page.evaluate_script("document.querySelector('.shell-tabs-mobile').getBoundingClientRect().top")
    expect(next_bottom).to be <= nav_top
    expect_no_horizontal_overflow
    3.times do
      click_button "Next"
      click_button "I don’t know — show me"
    end
    click_button "Round summary"
    expect(page).to have_css("h1", text: /Round complete/i)
    expect_no_horizontal_overflow
  end
end
