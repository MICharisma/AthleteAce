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
end
