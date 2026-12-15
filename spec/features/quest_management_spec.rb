require 'rails_helper'

RSpec.feature "Quest Management", type: :feature do
  let(:ace) do
    ace = create(:ace, 
      email: "test_ace@example.com", 
      password: "password123", 
      password_confirmation: "password123"
    )
    ace.confirm if ace.respond_to?(:confirm)
    ace
  end
  
  before do
    login_as(ace, scope: :ace)
  end
  
  scenario "Ace views available quests" do
    create_list(:quest, 3)
    
    visit quests_path
    
    expect(page).to have_content("Quests")
    expect(page).to have_css(".quest-card", count: 3)
  end
  
  scenario "Ace begins a quest" do
    quest = create(:quest, name: "Learn 90% of NL Central names")
    
    visit quest_path(quest)
    
    within "#quest_#{quest.id}" do
      click_button "Begin Quest"
    end
    
    expect(page).to have_content("have fun on your quest")
    
    expect(page).to have_content("Continue Quest")
    
    expect(page).to have_css(".quest-activity", text: "Begun 1")
  end
  
  scenario "Ace discovers a random quest" do
    create_list(:quest, 5)
    
    visit quests_path
    
    within ".navigation-container" do
      click_link "Begin Quest"
    end
    
    expect(page).to have_content("Quest Discovery")
    expect(page).to have_button("Begin Quest").or have_link("Continue Quest")
    expect(page).to have_link("Next Quest")
  end
  
  scenario "Ace abandons a quest" do
    quest = create(:quest)
    goal = create(:goal, ace: ace, quest: quest)
    
    visit quests_path
    
    expect(page).to have_content("Continue Quest")
    
    page.driver.submit :delete, goal_path(goal), {}
    
    expect(current_path).to eq(quests_path)
    
    expect(page).to have_content("You've abandoned the quest.")
    
    expect(page).to have_button("Begin Quest")
  end
  
  scenario "Ace views quest details with achievements" do
    quest = create(:quest, :with_achievements, achievements_count: 5, required_count: 3)
    
    visit quest_path(quest)
    
    expect(page).to have_content(quest.name)
    expect(page).to have_content(quest.description)
    
    expect(page).to have_content("Quest · 5 achievements")
    expect(page).to have_css("section[aria-label='Required achievements'] .quest-achievement", count: 3)
    expect(page).to have_css("section[aria-label='Optional achievements'] .quest-achievement", count: 2)
  end
end
