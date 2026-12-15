#!/usr/bin/env ruby
# frozen_string_literal: true

# Drive a verify instance in headless Chrome, one step per line, saving screenshots,
# page text and a transcript as evidence.
#
#   mise exec -- bundle exec ruby .agents/skills/verify-athleteace/scripts/journey.rb \
#     <run-name> <journey-label> <steps-file|->
#
# Steps (one per line, # comments allowed):
#   visit /teams                  load a path
#   sign_in lab.fan1@example.test sign in through the real form with the lab password
#   click Sign in                 click the link or button whose visible text matches exactly
#   click_css [data-x="y"]        click the first element matching a CSS selector
#   fill ace[email]=someone       set an input by name or id
#   expect Pacific                fail unless the page text contains this (case-insensitive)
#   expect_no Error               fail if the page text contains this
#   expect_css .rating-card       fail unless a selector matches
#   expect_path /players          fail unless the URL path starts with this
# Every expect step retries for up to 5 s before it fails. A click returns before Turbo
# updates the page, so put an expect between a click and the next shot.
#   wait 0.5                      pause for a client-side transition (seconds)
#   shot label                    save NN-label.png and NN-label.txt
#   viewport 390x844              resize the window (phone width, etc.)

require "fileutils"
require "selenium-webdriver"
require "uri"

root = File.expand_path("../../../..", __dir__)
name, label, steps_path = ARGV
abort "usage: journey.rb <run-name> <journey-label> <steps-file|->" unless name && label && steps_path

run_dir = File.join(root, "tmp/verify", name)
abort "no run #{name}; start one with up.sh" unless File.directory?(run_dir)
base = "http://127.0.0.1:#{File.read(File.join(run_dir, "port")).strip}"
out = File.join(root, "tmp/verify-evidence", name, label)
FileUtils.mkdir_p(out)
password = File.read(File.join(root, "db/oaken/base.rb"))[/password: "([^"]+)"/, 1]
steps = (steps_path == "-" ? $stdin.read : File.read(steps_path)).lines.map(&:strip).reject { _1.empty? || _1.start_with?("#") }

options = Selenium::WebDriver::Chrome::Options.new
%w[--headless=new --window-size=1366,900 --disable-gpu --no-first-run].each { options.add_argument _1 }
driver = Selenium::WebDriver.for :chrome, options: options
driver.manage.timeouts.implicit_wait = 3 # find_element waits; find_elements in checks is polled by `eventually`
log = File.open(File.join(out, "transcript.txt"), "w")
shots = 0
page_text = -> { driver.find_element(tag_name: "body").text }
shows = ->(text) { page_text.call.downcase.include?(text.downcase) } # CSS can uppercase headings
snap = lambda do |tag|
  shots += 1
  stem = format("%02d-%s", shots, tag.gsub(/[^a-z0-9_-]+/i, "_"))
  driver.save_screenshot(File.join(out, "#{stem}.png"))
  File.write(File.join(out, "#{stem}.txt"), "#{driver.current_url}\n\n#{page_text.call}")
  stem
end
# Retry a check for up to 5 s: Turbo answers clicks asynchronously.
eventually = lambda do |message, &check|
  Selenium::WebDriver::Wait.new(timeout: 5, ignore: [Selenium::WebDriver::Error::StaleElementReferenceError]).until(&check)
rescue Selenium::WebDriver::Error::TimeoutError
  raise message
end
say = ->(line) { log.puts(line); log.flush; puts line }
click_text = lambda do |text|
  literal = text.include?("'") ? %(concat('#{text.split("'").join(%q(', "'", '))}')) : "'#{text}'"
  xpath = "//a[normalize-space(.)=#{literal}] | //button[normalize-space(.)=#{literal}] | " \
          "//input[(@type='submit' or @type='button') and @value=#{literal}]"
  target = driver.find_elements(xpath: xpath).find(&:displayed?) || raise("no visible link or button #{text.inspect}")
  target.click
end

status = 0
begin
  steps.each do |step|
    verb, arg = step.split(/\s+/, 2)
    case verb
    when "visit" then driver.navigate.to(URI.join(base, arg).to_s)
    when "sign_in"
      driver.navigate.to("#{base}/aces/sign_in")
      driver.find_element(name: "ace[email]").send_keys(arg)
      driver.find_element(name: "ace[password]").send_keys(password)
      click_text.call("Sign in")
      begin
        Selenium::WebDriver::Wait.new(timeout: 10).until { !driver.current_url.include?("/aces/sign_in") }
      rescue Selenium::WebDriver::Error::TimeoutError
        raise "sign in failed for #{arg}"
      end
    when "click" then click_text.call(arg)
    when "click_css" then driver.find_element(css: arg).click
    when "fill"
      field, value = arg.split("=", 2)
      element = driver.find_elements(name: field).first || driver.find_element(id: field)
      element.clear
      element.send_keys(value)
    when "expect" then eventually.call("page lacks #{arg.inspect}") { shows.call(arg) }
    when "expect_no" then eventually.call("page shows #{arg.inspect}") { !shows.call(arg) }
    when "expect_css" then eventually.call("nothing matches #{arg}") { driver.find_elements(css: arg).any? }
    when "expect_path"
      eventually.call("path is #{URI(driver.current_url).path}, expected #{arg}") { URI(driver.current_url).path.start_with?(arg) }
    when "wait" then sleep Float(arg)
    when "shot" then arg = snap.call(arg)
    when "viewport"
      w, h = arg.split("x").map(&:to_i)
      driver.manage.window.resize_to(w, h)
    else raise "unknown step #{verb.inspect}"
    end
    say.call("ok   #{step}  -> #{URI(driver.current_url).request_uri}")
  end
rescue StandardError => e
  status = 1
  say.call("FAIL #{e.class}: #{e.message}")
  say.call("     at #{URI(driver.current_url).request_uri}; saved #{snap.call("failure")}")
ensure
  driver&.quit
  log.close
end
puts "evidence: #{out}"
exit status
