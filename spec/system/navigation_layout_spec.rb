require "rails_helper"

RSpec.describe "Navigation layout", type: :system do
  def viewport(width)
    page.driver.browser.execute_cdp "Emulation.setDeviceMetricsOverride", width: width, height: 800, deviceScaleFactor: 1, mobile: false
  end

  # Left and right edges of the brand, each side switch, and the account
  # controls, in the order they sit across the header.
  def header_edges
    page.evaluate_script(<<~JS)
      Array.from(document.querySelectorAll(".ace-brand, .shell-side, .nav-account")).map(element => {
        const box = element.getBoundingClientRect()
        return [ Math.round(box.left), Math.round(box.right) ]
      })
    JS
  end

  it "keeps a visitor's header controls apart on phones when Google sign-in is offered" do
    allow(Rails.application.config.x.google_oauth).to receive(:enabled).and_return(true)
    [ 320, 360, 375, 390, 430 ].each do |width|
      viewport width
      [ strength_path, feed_path ].each do |path|
        visit path
        expect(page).to have_css(".google-sign-in")
        header_edges.each_cons(2) do |(_, right), (left, _)|
          expect(right).to be <= left, "header controls overlap at #{width}px on #{path}: #{header_edges.inspect}"
        end
        expect_no_horizontal_overflow
      end
    end
  end

  it "remembers compact navigation and restores the labels on a phone" do
    sign_in create(:ace)
    viewport 1280
    visit strength_path
    expect(page).to have_css("#side-navigation", count: 1)
    width = rect("#side-navigation")["width"]
    click_button "Compact navigation"
    expect(page).to have_css(".rail-toggle[aria-pressed=true]")
    expect(rect("#side-navigation")["width"]).to be < width
    within("#side-navigation") { click_link "Games" }
    expect(page).to have_css("#side-navigation [aria-current=page]", text: "Games")
    expect(page).to have_css(".rail-toggle[aria-pressed=true]")
    viewport 390
    expect(page).to have_no_css(".rail-toggle")
    expect(rect("#side-navigation")["width"]).to eq(390)
    visit strength_path
    expect(page).to have_css(".tier-builder-fab")
    page.execute_script("window.scrollTo(0, document.body.scrollHeight)")
    expect(rect(".tier-builder-fab")["bottom"]).to be <= rect("#side-navigation")["top"]
    find(".tier-builder-fab").click
    expect(page).to have_css(".tier-builder-tray")
    expect(rect(".tier-builder-tray")["bottom"]).to be <= rect("#side-navigation")["top"]
    expect_no_horizontal_overflow
  end

  it "keeps staff controls and long destination names usable on narrow screens" do
    sign_in create(:ace, :admin)
    [320, 390, 820, 1280].each do |width|
      viewport width
      visit admin_path
      header_edges.each_cons(2) { |(_, right), (left, _)| expect(right).to be <= left }
      expect(page).to have_css("#side-navigation a", count: 6)
      expect_no_horizontal_overflow
    end
  end
end
