RSpec.configure do |config|
  config.before(:each, type: :system) do
    driven_by :selenium_chrome_headless
  end
  
  config.before(:each, type: :system, js: true) do
    driven_by :selenium_chrome_headless
  end
end

# Configure Capybara
Capybara.default_max_wait_time = 5
Capybara.server = :puma, { Silent: true }

# Between examples Capybara 3.40 clears cookies and local storage for the
# origin "*", which Chrome 158 rejects as an invalid URL. Clear them for the
# app server's origin, the only one these specs visit.
require "capybara/selenium/driver"
module ClearAppServerStorage
  def execute_cdp(command, **params)
    params[:origin] = Capybara.current_session.server.base_url if command == "Storage.clearDataForOrigin" && params[:origin] == "*"
    super
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend ClearAppServerStorage
