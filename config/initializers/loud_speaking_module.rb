LoudSpeakingModule.configure do |config|
  config.meter = ->(usage) { AiUse.record!(usage) }
  config.rates = {
    "jev-1.13.0" => { input: "0.042" },
    "gpt-6-luna" => { input: "0.10" }
  }
end
