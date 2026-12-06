ShoutOuts.account_class_name = "Ace"
ShoutOuts.post_extension_name = "AthleteAceShoutOutPost"
ShoutOuts.funding_adapter = -> { AthleteAceShoutOutFunding }
ShoutOuts.web_adapter = -> { AthleteAceShoutOutWeb }
Rails.application.config.to_prepare do
  ShoutOutDraft.normalizes :message, with: PlainText::NORMALIZER
end
ShoutOuts.event_handler = ->(event, account, **properties) { Ahoy::Event.track(event, user: account, **properties) }
