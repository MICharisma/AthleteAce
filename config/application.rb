require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_mailbox/engine"
require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"

Bundler.require(*Rails.groups)
require "mixing_board/mcp_request_size_limit"

module AthleteAce
  class Application < Rails::Application
    config.middleware.insert_before 0, MixingBoard::McpRequestSizeLimit

    config.load_defaults 8.1

    config.autoload_lib(ignore: %w[assets tasks micharisma_seeders])

    config.generators do |generators|
      generators.system_tests = nil
      generators.orm :active_record, primary_key_type: :uuid
    end
  end
end
