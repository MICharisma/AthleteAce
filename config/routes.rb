# AthleteAce Routes
# Routes are split into modular files for better organization

# Load filterable route helper
require_relative 'routes/filterable'

Rails.application.routes.draw do
  get ".well-known/oauth-protected-resource", to: "mcp/statements#resource"
  get ".well-known/oauth-protected-resource/mcp", to: "mcp/statements#resource"
  match "mcp", to: "mcp/statements#handle", via: [ :get, :post, :delete, :options ]

  # Load modular route files
  draw :auth          # Authentication (Devise)
  draw :rizz_auth     # Sign in with Rizz, claim handoff, back-channel logout
  draw :sports        # Core sports resources (index/show only)
  draw :locations     # Filterable location resources (auto-generated)
  draw :ratings       # Rating system
  draw :quests        # Quest and achievement system
  draw :games         # Strength training and games
  draw :design        # Design reference pages (not in production)

  ShoutOuts::Routes.draw(self, feed_controller: "feed", permalink_controller: "feed_posts", submissions_controller: "shout_outs", checkout: true)
  get "feed/leaders", to: "shout_out_leaderboards#index", as: :shout_out_leaderboard
  resource :wallet, only: [ :show, :create ]
  resources :stripe_purchases, only: :show do
    post :pay, on: :member
  end
  resources :payment_receipts, only: %i[index show], path: "receipts"
  post "stripe/webhook", to: "stripe_webhooks#create"
  resources :follows, only: [ :create, :destroy ]
  resources :player_groups
  mount Engagements::Engine => "/saved", as: :engagements
  mount TierLists::Engine => "/playbooks", as: :tier_lists
  get "/lists", to: redirect("/playbooks")
  get "/lists/*path", to: redirect("/playbooks/%{path}")
  get "browse", to: "browse#index", as: :browse
  namespace :api do
    namespace :v1 do
      resources :shots, only: :create
    end
  end
  namespace :admin do
    get "content-catalog", to: "content_catalog#index", as: :content_catalog
    get "moderation-oversight", to: "moderation_oversight#index", as: :moderation_oversight
    resources :player_histories, path: "player-history", only: :show
    resources :competitions, only: [ :index, :show ]
    resources :games, only: [ :index, :show ]
    resources :people, only: [ :index, :show, :update ] do
      post :credit_grants, on: :member, action: :grant_credit
    end
    resources :catalog_records, path: "sports-data", only: [ :index, :new, :create, :edit, :update ]
    resources :shots, only: [:index, :create, :edit, :update] do
      resources :captures, only: [:create, :update, :destroy]
    end
    resources :catalog_edits, only: [ :index, :show, :update ]
    scope "claims", constraints: { kind: /business|practice|statement/ } do
      get "/", to: "figure_claims#index", as: :figure_claims
      get ":kind/new", to: "figure_claims#new", as: :new_figure_claim
      post ":kind", to: "figure_claims#create", as: :create_figure_claim
      get ":kind/:id", to: "figure_claims#show", as: :figure_claim
      get ":kind/:id/edit", to: "figure_claims#edit", as: :edit_figure_claim
      patch ":kind/:id", to: "figure_claims#update", as: nil
      post ":kind/:id/review", to: "figure_claims#review", as: :review_figure_claim
      get ":kind/:claim_id/attestations/new", to: "attestations#new", as: :new_claim_attestation
      post ":kind/:claim_id/attestations", to: "attestations#create", as: :claim_attestations
      get ":kind/:claim_id/attestations/:id/edit", to: "attestations#edit", as: :edit_claim_attestation
      patch ":kind/:claim_id/attestations/:id", to: "attestations#update", as: :claim_attestation
      delete ":kind/:claim_id/attestations/:id", to: "attestations#destroy", as: nil
    end
    scope "claim-identities", constraints: { kind: /business|practice|protocol|topic/ } do
      get "/", to: "claim_identities#index", as: :claim_identities
      get ":kind/new", to: "claim_identities#new", as: :new_claim_identity
      post ":kind", to: "claim_identities#create", as: :create_claim_identity
    end
  end
  get "admin", to: "admin#index", as: :admin
  resource :shout_out_revenue, path: "admin/revenue", only: :show
  resource :theme_preference, only: :update
  get "search", to: "searches#index", as: :search
  resource :posting_status, only: :show, path: "account/posting"
  resource :shared_space, path: "shared-space", only: :show
  resources :ace_profiles, only: :show, path: "moderate/aces" do
    resources :posting_actions, only: :create
  end

  get "moderate", to: "moderation#index", as: :moderation
  get "moderate/log", to: "moderation#log", as: :moderation_log
  resources :escalations, path: "moderate/escalations", only: [ :index, :show, :create, :update ]
  resources :reports, path: "moderate/reports", only: [ :index, :show, :update ]
  post "reports", to: "content_reports#create", as: :content_reports
  get "moderate/content-reports", to: "content_reports#index", as: :moderate_content_reports
  patch "moderate/content-reports/:subject_type/:id", to: "content_reports#update", as: :moderate_content_report
  post "moderate/bulk", to: "moderation#bulk", as: :bulk_moderation
  get "moderate/:type/:id", to: "moderation#show", as: :moderation_item
  patch "moderate/:type/:id", to: "moderation#update"
  patch "moderate/:type/:id/edit_and_approve", to: "moderation#edit_and_approve", as: :edit_and_approve_moderation_item
  post "moderate/:type/:id/overturn", to: "moderation#overturn", as: :overturn_moderation_item
  post "moderate/:type/:id/compare", to: "moderation#compare", as: :compare_moderation_item

  # Application health check
  get "up" => "rails/health#show", as: :rails_health_check

  # PWA manifest and service worker (commented out - uncomment if needed)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Root route
  get "faq", to: "home#faq", as: :faq
  get "contact", to: "home#contact", as: :contact
  get "terms/payments", to: "home#payment_terms", as: :payment_terms
  root "home#index"
end
