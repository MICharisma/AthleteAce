module RizzSignIn
  class Onboarding
    Result = Struct.new(:status, :ace, :receipt)

    def self.call(**args)
      new(**args).call
    end

    def initialize(handoff:, attributes:)
      @handoff, @attributes = handoff, attributes
    end

    def call
      RizzClaimHandoff.transaction(requires_new: true) { onboard } || Result.new(:gone)
    end

    private

    def onboard
      @handoff.lock!
      return Result.new(:existing_email) if @handoff.claim_intent? && @handoff.usable?
      return Result.new(:gone) unless @handoff.usable? && RizzSignIn.configuration.issuer_origin?(@handoff.callback_uri)

      ace = Ace.new(@attributes.merge(password_attributes).merge(email: @handoff.email, google_uid: @handoff.google_uid))
      ace.skip_confirmation!
      return rejected(ace) unless ace.valid?

      @handoff.onboard! ace
      @handoff.consume! or raise ActiveRecord::Rollback
      Result.new(:onboarded, ace, RizzClaimReceipt.issue!(handoff: @handoff, operation_id: @handoff.operation_id))
    end

    def password_attributes
      password, confirmation = @attributes["password"].to_s, @attributes["password_confirmation"].to_s
      return { "password" => password, "password_confirmation" => confirmation } unless password.empty? && confirmation.empty?

      generated = Devise.friendly_token(32)
      { "password" => generated, "password_confirmation" => generated }
    end

    def rejected(ace)
      return Result.new(:invalid, ace) unless ace.errors.of_kind?(:email, :taken) || ace.errors.of_kind?(:google_uid, :taken)

      @handoff.switch_to_claim!
      Result.new(:existing_email)
    end
  end
end
