# frozen_string_literal: true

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
