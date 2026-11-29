class ShoutOutBoost < ApplicationRecord
  belongs_to :shout_out
  belongs_to :ace
  attr_readonly :amount_cents, :shout_out_id, :ace_id
  validates :amount_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :status, inclusion: { in: %w[spent refunded] }
  scope :spent, -> { where(status: "spent") }

  # The post's message was already approved, so a boost spends its credit at once.
  def self.purchase!(post:, ace:, amount_cents:, request_key:)
    post.with_lock do
      raise ArgumentError, "Only your own live shout-outs can be boosted." unless post.created_by_id == ace.id && post.live?
      existing = post.shout_out_boosts.find_by(request_key: request_key)
      if existing
        raise ArgumentError, "This boost was already submitted with a different amount." unless existing.amount_cents == amount_cents
        return existing
      end
      boost = post.shout_out_boosts.create!(ace: ace, amount_cents: amount_cents, request_key: request_key)
      CreditAccount.for(ace).apply!(source: boost, kind: "boost", available_delta: -amount_cents)
      Ahoy::Event.track "shout_out_boosted", user: ace, shout_out_id: post.id, amount_cents: amount_cents
      boost
    end
  end

  def refund!
    with_lock(requires_new: true) do
      return if status == "refunded"
      CreditAccount.for(ace).apply!(source: self, kind: "refund", available_delta: amount_cents)
      update!(status: "refunded")
    end
  end
end
