require "rails_helper"

RSpec.describe "The Give a Shout Out button's megaphone", type: :system do
  let(:button) { find(".shout-out-button") }

  # The pointer stays where the last example left it.
  before { page.driver.browser.action.move_to_location(0, 0).perform }

  # At rest, the drawn megaphone and every letter have been still for a moment.
  def let_it_rest
    page.evaluate_async_script(<<~JS, button)
      const [button, done] = arguments
      const canvas = button.querySelector("canvas")
      let last, since
      const watch = now => {
        const picture = canvas.toDataURL()
        const drawn = canvas.getContext("2d").getImageData(90, 90, 1, 1).data[3] > 0
        if (!drawn || picture !== last || button.getAnimations({ subtree: true }).length) [last, since] = [picture, now]
        now - since > 300 ? done() : requestAnimationFrame(watch)
      }
      requestAnimationFrame(watch)
    JS
  end

  def shouting? = page.evaluate_script("arguments[0].getAnimations({ subtree: true }).length > 0", button)
  def picture = page.evaluate_script("arguments[0].querySelector('canvas').toDataURL()", button)

  it "gathers when the button comes into view, then rests" do
    visit feed_path
    let_it_rest
    expect(shouting?).to be(false)
  end

  it "shouts again for a pointer" do
    visit feed_path
    let_it_rest
    button.hover
    expect(shouting?).to be(true)
  end

  it "shouts again for keyboard focus" do
    visit feed_path
    let_it_rest
    page.execute_script("arguments[0].focus({ focusVisible: true })", button)
    expect(shouting?).to be(true)
  end

  context "when the visitor prefers reduced motion" do
    before { page.driver.browser.execute_cdp "Emulation.setEmulatedMedia", features: [ { name: "prefers-reduced-motion", value: "reduce" } ] }
    after { page.driver.browser.execute_cdp "Emulation.setEmulatedMedia", features: [] }

    it "draws a megaphone that stays still under a pointer" do
      visit feed_path
      let_it_rest
      expect { button.hover }.not_to change { [ picture, shouting? ] }
    end
  end
end
