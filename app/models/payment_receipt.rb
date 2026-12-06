class PaymentReceipt < ApplicationRecord
  FIRST_SEQUENCE_NUMBER = 1001

  belongs_to :ace
  belongs_to :stripe_purchase
  has_one :shout_out, through: :stripe_purchase

  validates :receipt_number, presence: true, uniqueness: true
  validates :sequence_number, numericality: { only_integer: true, greater_than_or_equal_to: FIRST_SEQUENCE_NUMBER }, uniqueness: true
  validates :amount_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :currency, inclusion: { in: %w[usd] }
  validates :issued_at, presence: true

  before_update { raise ActiveRecord::ReadOnlyRecord, "Payment receipts are immutable" }
  before_destroy { raise ActiveRecord::ReadOnlyRecord, "Payment receipts are immutable" }

  # Numbers come from a transaction-scoped advisory lock rather than a database
  # sequence, so a rolled-back purchase never leaves a gap in the numbering.
  def self.issue_for!(purchase)
    raise ArgumentError, "Receipts are issued only for paid purchases." unless purchase.status == "paid"

    find_by(stripe_purchase_id: purchase.id) || transaction(requires_new: true) do
      connection.execute "SELECT pg_advisory_xact_lock(hashtext('payment_receipts_sequence'))"
      find_by(stripe_purchase_id: purchase.id) || create_numbered!(purchase)
    end
  end

  def self.create_numbered!(purchase)
    sequence = (maximum(:sequence_number) || FIRST_SEQUENCE_NUMBER - 1) + 1
    now = Time.current.utc
    number = "#{BillingConfig.receipt_prefix}-#{now.year}-#{format '%06d', sequence}"
    create! ace: purchase.ace, stripe_purchase: purchase, receipt_number: number, sequence_number: sequence,
      amount_cents: purchase.amount_cents, currency: "usd", issued_at: now,
      snapshot: snapshot_for(purchase, number: number, issued_at: now)
  end
  private_class_method :create_numbered!

  def self.snapshot_for(purchase, number:, issued_at:)
    shout_out = purchase.shout_out
    {
      receipt_number: number, issued_at: issued_at.iso8601, amount_cents: purchase.amount_cents, currency: "usd",
      kind: shout_out ? "shout_out_bid" : "credit_top_up",
      line_item_description: shout_out ? "AthleteAce credit for a shout-out bid to #{shout_out.target_name}" : "AthleteAce credit top-up",
      target_name: shout_out&.target_name,
      buyer_username: purchase.ace.username, buyer_email: purchase.ace.email,
      stripe_session_id: purchase.stripe_session_id, stripe_payment_intent_id: purchase.stripe_payment_intent_id,
      legal_entity_name: BillingConfig.legal_entity_name, business_address: BillingConfig.business_address,
      billing_email: BillingConfig.billing_email, tax_statement: BillingConfig.tax_statement,
      terms_version: BillingConfig.terms_version
    }.compact
  end
  private_class_method :snapshot_for

  def shout_out_bid?
    snapshot["kind"] == "shout_out_bid"
  end

  def amount
    amount_cents / 100.to_d
  end
end
