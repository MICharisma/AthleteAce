module RizzSignIn
  Error = RizzAuth::Error
  InvalidToken = RizzAuth::InvalidToken
  Unavailable = RizzAuth::Unavailable
  Configuration = RizzAuth::Configuration
  HttpClient = RizzAuth::HttpClient
  JwksClient = RizzAuth::JwksClient
  TokenVerifier = RizzAuth::TokenVerifier
  Client = RizzAuth::Client

  def self.configuration
    RizzAuth.configuration
  end

  def self.enabled?
    RizzAuth.enabled?
  end

  def self.mask_email(email)
    RizzAuth.mask_email(email)
  end
end
