Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :code, :state, :_key, :crypt, :salt, :certificate, :otp, :ssn, :cvv, :cvc, :handoff, :receipt, :logout_token
]
