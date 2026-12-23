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
end
