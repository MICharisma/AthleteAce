class ShoutOutBoost < ApplicationRecord
  belongs_to :shout_out
  belongs_to :ace
  attr_readonly :amount_cents, :shout_out_id, :ace_id
  validates :amount_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :status, inclusion: { in: %w[spent refunded cancelled] }
  scope :spent, -> { where(status: "spent") }

  # Anyone may boost a live shout-out. The message was already approved, so a
  # boost spends the booster's credit at once.
  def self.purchase!(post:, ace:, amount_cents:, request_key:)
    post.with_lock do
      raise ArgumentError, "Only live shout-outs can be boosted." unless post.live?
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

  # A boost's credit is used up on the same curve as its feed weight, so the
  # unused part is the share of the amount whose weight hasn't faded yet.
  def remaining_cents(at: Time.current)
    return 0 unless status == "spent"

    faded = 0.5**([ at - created_at, 0 ].max / ShoutOutFeed::HALF_LIFE.to_f)
    (amount_cents * faded).round.clamp(0, amount_cents)
  end

  # The post's creator ends a boost. Its weight stops now, and the credit it
  # hasn't used goes back to the ace who boosted.
  def cancel!
    shout_out.with_lock do
      with_lock(requires_new: true) do
        return self unless status == "spent"

        returned = remaining_cents
        CreditAccount.for(ace).apply!(source: self, kind: "boost_cancelled", available_delta: returned) if returned.positive?
        update!(status: "cancelled", returned_cents: returned, cancelled_at: Time.current)
        Ahoy::Event.track "shout_out_boost_cancelled", user: shout_out.created_by, shout_out_id: shout_out_id, amount_cents: amount_cents, returned_cents: returned
      end
    end
    self
  end

  # A taken-down post returns the whole amount.
  def refund!
    with_lock(requires_new: true) do
      return if status != "spent"

      CreditAccount.for(ace).apply!(source: self, kind: "refund", available_delta: amount_cents)
      update!(status: "refunded", returned_cents: amount_cents)
    end
  end

  def views_since
    shout_out.shout_out_views.where(created_at: created_at..(cancelled_at || Time.current)).count
  end
end
