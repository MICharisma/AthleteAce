# Every metered AI call is stored as an AiUse, priced from what AthleteAce pays for the models it calls,
# in US dollars per million tokens; a model left out is metered with no estimated cost.
LoudSpeakingModule.configure do |config|
  config.meter = ->(usage) { AiUse.record!(usage) }
  config.rates = {
    "jev-1.13.0" => { input: "0.042" }, # TypeSafe System One decisions, billed on input
    "gpt-6-luna" => { input: "0.10" }   # OpenAI decisions, billed on input
  }
end
