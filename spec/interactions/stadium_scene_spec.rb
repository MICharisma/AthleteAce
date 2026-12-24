require "rails_helper"

RSpec.describe "Stadium scene" do
  it "moves between locations by name in a browser that can't draw the stadium" do
    sign_in create(:ace)
    visit root_path

    within(".scene-places") do
      expect(all("button").map(&:text)).to eq [ "Field", "Box office", "Locker room", "Seats", "Utility area", "Concessions", "Announcer booth" ]
      click_button "Locker room"
      expect(page).to have_css("button[aria-current]", count: 1, text: "Locker room")
    end
    expect(page).to have_css("h1", text: "Locker room")
  end

  it "links each place to the pages that belong there" do
    sign_in create(:ace)
    visit root_path
    expect(find(".scene-links:not([hidden])").all("a").map(&:text)).to eq [ "Play", "Games", "Leaders" ]

    click_button "Locker room"
    within(".scene-links:not([hidden])") do
      expect(all("a").map(&:text)).to eq [ "Profile", "Players", "Playbooks" ]
      click_link "Playbooks"
    end
    expect(page).to have_current_path(tier_lists_path)
  end

  it "keeps the staff doors in the utility area for staff" do
    { create(:ace) => [ "Settings" ], create(:ace, role: "moderator") => [ "Settings", "Moderate" ],
      create(:ace, role: "admin") => [ "Settings", "Moderate", "Admin" ] }.each do |ace, doors|
      sign_in ace
      visit root_path
      click_button "Utility area"
      expect(find(".scene-links:not([hidden])").all("a").map(&:text)).to eq(doors)
    end
  end
end
