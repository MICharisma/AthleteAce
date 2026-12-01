class AthleteAceShoutOutFunding
  def self.reserve_bid?(payment_method, bid_cents)
    raise ArgumentError, "Choose credit or Stripe." unless %w[credit stripe].include?(payment_method)
    if payment_method == "stripe" && !bid_cents.between?(50, 99_999_999)
      raise ArgumentError, "Direct payments must be between $0.50 and $999,999.99."
    end

    payment_method == "credit"
  end

  def self.apply!(account:, **operation)
    CreditAccount.for(account).apply!(**operation)
  end
end
