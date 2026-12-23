require "rails_helper"

RSpec.describe "Stadium scene layout", type: :system do
  it "fits a phone, with the location buttons on screen" do
    phone_viewport
    expect_pages_to_fit design_stadium_path
    expect(rect(".scene-places")["bottom"]).to be <= page.evaluate_script("window.innerHeight")
  end
end
