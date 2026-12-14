module PageRenderingHelper
  def create_complete_test_data
    sport = create(:sport)
    country = create(:country)
    state = create(:state, country: country)
    city = create(:city, state: state)
    stadium = create(:stadium, city: city)
    league = create(:league, sport: sport, jurisdiction: country)
    conference = create(:conference, league: league)
    division = create(:division, conference: conference)
    team = create(:team, league: league, stadium: stadium)
    player = create(:player, team: team)
    quest = create(:quest)
    spectrum = create(:spectrum)
    achievement = create(:achievement)
    
    create(:membership, team: team, division: division, active: true)
    
    {
      sport: sport,
      country: country,
      state: state,
      city: city,
      stadium: stadium,
      league: league,
      conference: conference,
      division: division,
      team: team,
      player: player,
      quest: quest,
      spectrum: spectrum,
      achievement: achievement
    }
  end

  def expect_standard_navigation
    expect(page).to have_css(".navigation-container")
  end

  def expect_index_structure
    expect(page).to have_css(".index-collection")
  end

  def expect_filter_context(filter_names)
    Array(filter_names).each do |name|
      expect(page).to have_content(name)
    end
  end

  def expect_game_structure
    expect(page).to have_css(".game-container")
    expect(page).to have_css(".subject-card")
    expect(page).to have_css(".choices-grid")
  end

  def expect_error_handling(status_code)
    expect(page).to have_http_status(status_code)
  end
end

RSpec.configure do |config|
  config.include PageRenderingHelper, type: :system
  config.include PageRenderingHelper, type: :feature
end