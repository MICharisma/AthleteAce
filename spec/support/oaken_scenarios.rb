# frozen_string_literal: true

module OakenScenarios
  def load_oaken_scenario(*identifiers, seed: nil)
    previous_seed = ENV["SCENARIO_SEED"]
    ENV["SCENARIO_SEED"] = seed.to_s unless seed.nil?
    Oaken.seed(*identifiers)
  ensure
    if previous_seed.nil?
      ENV.delete("SCENARIO_SEED")
    else
      ENV["SCENARIO_SEED"] = previous_seed
    end
  end
end

RSpec.configure do |config|
  config.include Oaken.loader.context, :oaken if defined?(Oaken)
  config.include OakenScenarios, :oaken
end
