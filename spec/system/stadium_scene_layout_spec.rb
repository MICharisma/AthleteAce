require "rails_helper"

RSpec.describe "Stadium scene layout", type: :system do
  it "fits a phone at home, with the location buttons on screen" do
    sign_in create(:ace, :admin)
    phone_viewport
    expect_pages_to_fit root_path
    expect(rect(".scene-places")["bottom"]).to be <= page.evaluate_script("window.innerHeight")
  end

  it "keeps the sign-in message off the location buttons" do
    ace = create(:ace)
    visit new_ace_session_path
    within(".account-form") do
      fill_in "ace[email]", with: ace.email
      fill_in "ace[password]", with: ace.password
      find("[type=submit]").click
    end
    expect(page).to have_css(".flash-notice")
    page.current_window.resize_to(1024, 800)
    expect(rect(".flash-notice")["bottom"]).to be <= rect(".scene-places")["top"]
  end
end
