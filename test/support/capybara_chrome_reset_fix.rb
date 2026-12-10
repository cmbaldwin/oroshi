# frozen_string_literal: true

# Capybara 3.40's ChromeDriver#reset! ends with
#   execute_cdp("Storage.clearDataForOrigin", origin: "*", ...)
# Chrome >= ~150 rejects the "*" wildcard ("invalid argument: * is not a valid URL"),
# which made every Selenium system test error in teardown/reset. Clear cookies
# browser-wide and storage for the app server's real origin instead.
require "selenium-webdriver"
require "capybara/selenium/driver"
require "capybara/selenium/driver_specializations/chrome_driver"

module CapybaraChromeWildcardOriginFix
  private

  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
    server = Capybara.current_session.server
    origin = server && "http://#{server.host}:#{server.port}"
    super(cmd, params.merge(origin: origin)) if origin
  rescue Selenium::WebDriver::Error::WebDriverError
    nil
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeWildcardOriginFix)
