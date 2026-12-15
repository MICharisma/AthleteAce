module RizzSignIn
  module BackchannelLogout
    module_function

    def call(claims)
      ApplicationRecord.transaction do
        RizzBackchannelLogoutEvent.create!(jti: claims["jti"], rizz_sub: claims["sub"], rizz_epoch: claims["rizz_epoch"], processed_at: Time.current)
        binding = AceRizzBinding.lock.find_by(rizz_sub: claims["sub"])
        next unless binding && claims["rizz_epoch"] > binding.rizz_session_epoch

        binding.update!(rizz_session_epoch: claims["rizz_epoch"], status: "disconnected", disconnected_at: Time.current)
      end
    rescue ActiveRecord::RecordNotUnique
      nil
    end
  end
end
