ShoutOuts.account_class_name = "Ace"
ShoutOuts.post_extension_name = "AthleteAceShoutOutPost"
ShoutOuts.funding_adapter = -> { AthleteAceShoutOutFunding }
ShoutOuts.web_adapter = -> { AthleteAceShoutOutWeb }
ShoutOuts.event_handler = ->(event, account, **properties) { Ahoy::Event.track(event, user: account, **properties) }
