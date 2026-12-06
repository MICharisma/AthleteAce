# frozen_string_literal: true

Rails.application.config.to_prepare do
  MixingBoard.configuration.authorize_adapter = MixingBoard::TableAuthorizer.new(
    fallback: AthleteAceModerationAuthorizer,
    actor_eligible: ->(ace) { !ace.suspended? }
  )
end

MixingBoard.configure do |config|
  config.default_attribution = "AthleteAce Moderation"
  config.event_handler = ->(event, actor, **properties) {
    Ahoy::Event.track(event, user: actor, **properties) if defined?(Ahoy::Event) && Ahoy::Event.respond_to?(:track)
  }

  config.register_subject "ShoutOut",
    category: :short_post,
    content_fields: [ :message, :target_name ],
    queue_scope: ->(scope) { scope.where.not(funding_status: "unfunded") },
    reportable: true,
    appealable: true,
    promotable: true

  %w[Quest Achievement Highlight Spectrum].each do |type_name|
    config.register_subject type_name,
      category: :other,
      reportable: true,
      appealable: true,
      promotable: true
  end

  config.register_subject "TierLists::List",
    category: :list,
    reportable: true,
    appealable: false,
    promotable: true

  config.register_subject "Rating",
    category: :other,
    reportable: true,
    appealable: false,
    promotable: false

  config.register_subject "Ace",
    category: :profile,
    reportable: true,
    appealable: false,
    promotable: false

  %w[FigureBusinessRelationship FigurePracticeRelationship AttributedStatement].each do |claim_type|
    config.register_subject claim_type,
      category: :claim,
      reportable: true,
      appealable: false,
      promotable: true
  end
end
