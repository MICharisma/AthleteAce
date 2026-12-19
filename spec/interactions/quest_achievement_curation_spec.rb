require "rails_helper"

RSpec.describe "Quest and achievement curation" do
  let(:ace) { create(:ace) }
  let(:team) { create(:team, territory: "Boston", mascot: "Celtics", abbreviation: "BOS") }
  let!(:achievement) { create(:achievement, name: "Learn the Celtics", target: team, roster_level: "fluency") }
  let!(:quest) { create(:quest, name: "Eastern Tour", description: "Know the eastern rosters.") }
  let!(:highlight) { create(:highlight, quest: quest, achievement: achievement, required: true) }
  let!(:list) { TierLists::List.create!(name: "My Study Plan", owner: ace, privacy: :published) }

  before do
    sign_in ace
  end

  it "keeps an optional achievement optional while correcting its position in a new quest" do
    other = create(:quest, name: "Division tour")
    visit new_highlight_path(achievement_id: achievement.id)
    select other.name, from: "Select Quest"
    expect(page).to have_checked_field("Required Achievement")
    uncheck "Required Achievement"
    fill_in "Position (optional)", with: "-1"
    click_button "Add to Quest"
    expect(page).to have_css("#error_explanation", text: "Position must be greater than or equal to 0")
    expect(page).to have_unchecked_field("Required Achievement")
    fill_in "Position (optional)", with: "2"
    click_button "Add to Quest"
    expect(page).to have_current_path(quest_path(other))
    expect(other.highlights.sole).to have_attributes(achievement: achievement, position: 2, required: false)
  end

  it "engages with and adds a Quest to the active playbook in place" do
    visit quest_path(quest)

    find("#action_bar_quest_#{quest.id} summary").click
    within("#action_bar_quest_#{quest.id}") { click_button "Save" }
    expect(page).to have_css("#action_bar_quest_#{quest.id}:not([open]) .engagements-radial-indicator--bookmark.is-active")

    find("#action_bar_quest_#{quest.id} summary").click
    within("#action_bar_quest_#{quest.id}") do
      expect(page).to have_button("Saved")
      click_button "Follow"
    end
    expect(page).to have_css("#action_bar_quest_#{quest.id}:not([open]) .engagements-radial-indicator--follow.is-active")
    expect(ace.engagements.where(engageable: quest).pluck(:kind)).to match_array(%w[bookmark follow])

    find("header .playbook-item-action").click
    expect(page).to have_css("header .playbook-item-action[data-playbook-state='added']", text: "In playbook")
    expect(list.listed_items.reload.map(&:content)).to include(quest)
  end

  it "engages with and adds an Achievement to the active playbook in place" do
    visit achievement_path(achievement)

    find("#action_bar_achievement_#{achievement.id} summary").click
    within("#action_bar_achievement_#{achievement.id}") { click_button "Favorite" }
    expect(page).to have_css("#action_bar_achievement_#{achievement.id}:not([open]) .engagements-radial-indicator--favorite.is-active")
    expect(ace.engagements.favorite.where(engageable: achievement)).to exist

    find("header .playbook-item-action").click
    expect(page).to have_css("header .playbook-item-action[data-playbook-state='added']", text: "In playbook")
    expect(list.listed_items.reload.map(&:content)).to include(achievement)
  end
end
