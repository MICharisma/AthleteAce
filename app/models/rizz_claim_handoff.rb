class RizzClaimHandoff < ApplicationRecord
  PROOF_WINDOW = 5.minutes
  LIFETIME = 10.minutes
  SPEAKER_LABEL_MAX = 120
  INTENTS = %w[claim create].freeze

  belongs_to :verified_ace, class_name: "Ace", optional: true

  validates :handoff_jti, :operation_id, :speaker_label, :callback_uri, :browser_token_digest, :expires_at, presence: true
  validates :intent, inclusion: { in: INTENTS }
  validates :email, presence: true, if: :create_intent?

  INTENTS.each do |name|
    define_method(:"#{name}_intent?") { intent == name }
  end

  def self.digest(token)
    Digest::SHA256.hexdigest(token.to_s)
  end

  def self.acceptable?(claims)
    RizzSignIn.configuration.issuer_origin?(claims["callback_uri"]) && claims["speaker_label"].length <= SPEAKER_LABEL_MAX
  end

  def self.start!(claims, intent: "claim", expires_at: LIFETIME.from_now)
    token = SecureRandom.urlsafe_base64(32)
    create_attributes = intent == "create" ? claims.slice("email", "display_name").symbolize_keys.merge(suggested_username: claims["username"]) : {}
    handoff = create!({ handoff_jti: claims["jti"], operation_id: claims["operation_id"], speaker_label: claims["speaker_label"],
      callback_uri: claims["callback_uri"], browser_token_digest: digest(token), expires_at: expires_at, intent: intent }.merge(create_attributes))
    [ handoff, token ]
  end

  def self.purge_spent_drafts!
    stale = where(consumed_at: nil, expires_at: ..Time.current)
      .or(where(consumed_at: ...(RizzClaimReceipt::LIFETIME + 5.seconds).ago))
    with_draft_data = where.not(email: nil)
      .or(where.not(encrypted_password: nil))
      .or(where.not(google_uid: nil))
      .or(where.not(username: nil))
      .or(where.not(display_name: nil))
      .or(where.not(suggested_username: nil))
    stale.merge(with_draft_data)
      .update_all(email: nil, username: nil, display_name: nil, encrypted_password: nil, suggested_username: nil, google_uid: nil)
  end

  def return_url(receipt)
    "#{callback_uri}#{callback_uri.include?("?") ? "&" : "?"}#{{ operation_id: operation_id, receipt: receipt }.to_query}"
  end

  def usable?
    consumed_at.nil? && expires_at.future?
  end

  def proven?
    verified_ace_id.present? && verified_at.present? && verified_at > PROOF_WINDOW.ago
  end

  def prove!(ace)
    update!(verified_ace: ace, verified_at: Time.current)
  end

  def onboard!(ace)
    update!(username: ace.username, display_name: ace.display_name, encrypted_password: ace.encrypted_password)
  end

  def build_ace
    Ace.build_with_password_digest(encrypted_password, email: email, username: username, display_name: display_name, google_uid: google_uid)
  end

  def discard_draft!
    update_columns(email: nil, username: nil, display_name: nil, encrypted_password: nil, suggested_username: nil, google_uid: nil)
  end

  def cancel_create!
    with_lock { discard_draft! if consume! }
  end

  def switch_to_claim!
    update!(intent: "claim", email: nil, username: nil, display_name: nil, encrypted_password: nil,
      suggested_username: nil, google_uid: nil, verified_ace: nil, verified_at: nil)
  end

  def consume!
    self.class.where(id: id, consumed_at: nil).where("expires_at > ?", Time.current).update_all(consumed_at: Time.current, updated_at: Time.current) == 1
  end
end
