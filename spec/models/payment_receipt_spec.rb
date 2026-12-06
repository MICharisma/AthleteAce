require "rails_helper"

RSpec.describe PaymentReceipt do
  let(:ace) { create(:ace, username: "baseline_bea", email: "bea.okafor@example.com") }

  around { |example| travel_to(Time.utc(2026, 12, 6, 15, 30)) { example.run } }

  def paid_purchase(amount_cents: 1200, **attributes)
    create(:stripe_purchase, :paid, ace: ace, amount_cents: amount_cents, **attributes)
  end

  it "numbers receipts in order starting after 1000 within the issue year" do
    numbers = [ paid_purchase, paid_purchase(amount_cents: 800) ].map { |purchase| described_class.issue_for!(purchase).receipt_number }

    expect(numbers).to eq(%w[AA-2026-001001 AA-2026-001002])
  end

  it "returns the existing receipt when issued again for the same purchase" do
    purchase = paid_purchase
    first = described_class.issue_for!(purchase)

    expect { described_class.issue_for!(purchase) }.not_to change(described_class, :count)
    expect(described_class.issue_for!(purchase)).to eq(first)
  end

  it "refuses purchases that Stripe has not confirmed as paid" do
    purchase = create(:stripe_purchase, ace: ace)

    expect { described_class.issue_for!(purchase) }.to raise_error(ArgumentError, /paid purchases/)
    expect(described_class.count).to eq(0)
  end

  it "records the buyer, payment, and billing details at issue time" do
    purchase = paid_purchase

    expect(described_class.issue_for!(purchase).snapshot).to include(
      "receipt_number" => "AA-2026-001001", "issued_at" => "2026-12-06T15:30:00Z", "amount_cents" => 1200,
      "currency" => "usd", "kind" => "credit_top_up", "line_item_description" => "AthleteAce credit top-up",
      "buyer_username" => "baseline_bea", "buyer_email" => "bea.okafor@example.com",
      "stripe_session_id" => "cs_test_#{purchase.id}", "stripe_payment_intent_id" => "pi_test_#{purchase.id}",
      "legal_entity_name" => BillingConfig.legal_entity_name, "terms_version" => BillingConfig.terms_version
    )
  end

  it "describes a direct shout-out bid with its target" do
    draft = create(:shout_out_draft, author: ace, target: create(:team))
    post = ShoutOutSubmission.call(draft: draft, revision: 0, bid_cents: 300, payment_method: "stripe")
    receipt = described_class.issue_for!(paid_purchase(amount_cents: 300, shout_out: post))

    expect(receipt.snapshot).to include("kind" => "shout_out_bid", "target_name" => post.target_name)
    expect(receipt.shout_out).to eq(post)
  end

  it "keeps its billing details when the billing settings change later" do
    receipt = described_class.issue_for!(paid_purchase)
    original = receipt.snapshot

    saved = ENV.values_at("BILLING_LEGAL_ENTITY_NAME", "BILLING_TERMS_VERSION")
    ENV["BILLING_LEGAL_ENTITY_NAME"] = "Renamed Holdings LLC"
    ENV["BILLING_TERMS_VERSION"] = "2027-03-01"

    expect(BillingConfig.legal_entity_name).to eq("Renamed Holdings LLC")
    expect(receipt.reload.snapshot).to eq(original)
    expect(described_class.issue_for!(receipt.stripe_purchase).snapshot["terms_version"]).to eq(original["terms_version"])
  ensure
    %w[BILLING_LEGAL_ENTITY_NAME BILLING_TERMS_VERSION].zip(saved.to_a).each { |key, value| value ? ENV[key] = value : ENV.delete(key) }
  end

  it "cannot be changed or deleted once issued" do
    receipt = described_class.issue_for!(paid_purchase)

    expect { receipt.update!(amount_cents: 1) }.to raise_error(ActiveRecord::ReadOnlyRecord)
    expect { receipt.destroy }.to raise_error(ActiveRecord::ReadOnlyRecord)
    expect(receipt.reload.amount_cents).to eq(1200)
  end
end
