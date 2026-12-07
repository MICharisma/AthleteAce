# frozen_string_literal: true

# Examples change LoudSpeakingModule's settings to try a refusal or catch what is metered, and some reset
# it outright; put the app's own settings (its meter and rates) back after each one.
RSpec.configure do |config|
  config.around do |example|
    saved = LoudSpeakingModule.configuration.dup
    example.run
  ensure
    LoudSpeakingModule.reset_configuration!
    LoudSpeakingModule.configure do |current|
      (LoudSpeakingModule::Configuration::CHECKS + %i[default_preference meter rates]).each do |setting|
        current.public_send("#{setting}=", saved.public_send(setting))
      end
    end
  end
end
