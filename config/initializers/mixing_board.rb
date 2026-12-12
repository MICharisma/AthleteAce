# frozen_string_literal: true

Rails.application.config.to_prepare do
  MixingBoard.configuration.authorize_adapter = MixingBoard::TableAuthorizer.new(
    domain: :athlete_ace, role_for: :role.to_proc,
    fallback: AthleteAceModerationAuthorizer,
    actor_eligible: ->(ace) { ace.is_a?(Ace) && !ace.suspended? }
  )
end

MixingBoard.configure do |config|
  config.default_attribution = "AthleteAce Moderation"
  config.event_handler = ->(event, actor, **properties) {
    Ahoy::Event.track(event, user: actor, **properties) if defined?(Ahoy::Event) && Ahoy::Event.respond_to?(:track)
  }

  config.register_subject "ShoutOut",
    category: :short_post,
    content_fields: %i[message bid_cents target_name],
    editable_fields: [],
    owner_column: :created_by_id,
    queue_includes: [ :created_by, { target_links: :target } ],
    queue_scope: ->(scope) { scope.where.not(funding_status: "unfunded") },
    queueable: true,
    reportable: true,
    appealable: true,
    promotable: true

  config.register_subject "Quest",
    category: :other,
    content_fields: %i[name description],
    editable_fields: %w[name description],
    owner_column: :created_by_id,
    queue_includes: [ :created_by ],
    queueable: true,
    reportable: true,
    appealable: true,
    promotable: true

  config.register_subject "Achievement",
    category: :other,
    content_fields: %i[name description target_type target_id roster_level],
    editable_fields: %w[name description],
    owner_column: :created_by_id,
    queue_includes: [ :created_by, :target ],
    queueable: true,
    reportable: true,
    appealable: true,
    promotable: true

  config.register_subject "Highlight",
    category: :other,
    content_fields: %i[quest_id achievement_id position required],
    editable_fields: %w[position required],
    owner_column: :created_by_id,
    queue_includes: [ :created_by, :quest, :achievement ],
    queueable: true,
    reportable: true,
    appealable: true,
    promotable: true

  config.register_subject "Spectrum",
    category: :other,
    content_fields: %i[name description low_label high_label],
    editable_fields: %w[name description low_label high_label],
    owner_column: :created_by_id,
    queue_includes: [ :created_by ],
    queueable: true,
    reportable: true,
    appealable: true,
    promotable: true

  config.register_tier_lists(promotable: true)

  config.register_subject "Rating",
    category: :other,
    content_fields: [ :notes ],
    owner_column: :ace_id,
    queue_scope: ->(scope) { scope.active.where.not(notes: [nil, ""]) },
    queueable: true,
    reportable: true,
    appealable: false,
    promotable: false

  config.register_subject "Ace",
    category: :profile,
    queueable: false,
    reportable: true,
    appealable: false,
    promotable: false

  %w[FigureBusinessRelationship FigurePracticeRelationship AttributedStatement].each do |claim_type|
    config.register_subject claim_type,
      category: :claim,
      queueable: false,
      reportable: true,
      appealable: false,
      promotable: true
  end
end
