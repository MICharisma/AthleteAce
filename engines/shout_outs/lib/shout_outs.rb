require "pagy"
require "turbo-rails"
require "shout_outs/engine"
require "shout_outs/routes"

module ShoutOuts
  mattr_accessor :account_class_name, default: "User"
  mattr_accessor :controller_class_name, default: "ApplicationController"
  mattr_accessor :post_extension_name
  mattr_accessor :funding_adapter
  mattr_accessor :web_adapter
  mattr_accessor :event_handler

  def self.track(event, account, **properties)
    event_handler&.call(event, account, **properties)
  end

  class ReviewConflict < StandardError; end
end
