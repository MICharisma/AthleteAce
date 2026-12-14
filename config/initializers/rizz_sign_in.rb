require "rizz_auth/omniauth/rizz_claim_google"

Rails.application.config.middleware.use OmniAuth::Strategies::RizzClaimGoogle, ENV["GOOGLE_CLIENT_ID"], ENV["GOOGLE_CLIENT_SECRET"],
  **RizzAuth::OmniAuth::RizzClaimGoogle.middleware_options(enabled_check: -> { RizzSignIn.enabled? && Rails.application.config.x.google_oauth.enabled })

Rails.application.config.after_initialize do
  devise_failure = OmniAuth.config.on_failure
  OmniAuth.config.on_failure = proc do |env|
    if env["PATH_INFO"].to_s.start_with?("/auth/rizz/claim/google")
      RizzAuth::ClaimsController.action(:google_failure).call(env)
    else
      devise_failure.call(env)
    end
  end
end

RizzAuth::WardenHook.install!(
  scope: :ace,
  enabled: -> { RizzSignIn.enabled? },
  binding_lookup: ->(binding_id, ace) {
    status, epoch, ace_id = AceRizzBinding.where(id: binding_id).pick(:status, :rizz_session_epoch, :ace_id)
    { active: status == "active" && ace_id == ace.id, epoch: epoch }
  },
  remember_cookie: :remember_ace_token
)
