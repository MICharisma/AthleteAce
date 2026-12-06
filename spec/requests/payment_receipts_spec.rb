require "rails_helper"

RSpec.describe "Payment receipts", type: :request do
  let(:ace) { create(:ace, username: "rim_runner", email: "jo.alvarez@example.com") }

  def receipt_for(owner, amount_cents: 1500)
    PaymentReceipt.issue_for!(create(:stripe_purchase, :paid, ace: owner, amount_cents: amount_cents))
  end

  it "sends guests to sign in" do
    get payment_receipts_path

    expect(response).to redirect_to(new_ace_session_path)
  end

  it "lists only the signed-in ace's receipts, newest first" do
    older = receipt_for(ace, amount_cents: 600)
    newer = receipt_for(ace, amount_cents: 900)
    others = receipt_for(create(:ace))
    sign_in ace

    get payment_receipts_path

    numbers = response.parsed_body.css(".wallet-history li strong a").map(&:text)
    expect(numbers).to eq([ newer.receipt_number, older.receipt_number ])
    expect(numbers).not_to include(others.receipt_number)
  end

  it "shows the recorded receipt details with links to the PDF and shout-outs" do
    receipt = receipt_for(ace)
    sign_in ace

    get payment_receipt_path(receipt)

    page = response.parsed_body
    expect(page.at_css("#payment-receipt-title").text).to eq(receipt.receipt_number)
    expect(page.css(".payment-receipt dd").map(&:text)).to include("$15.00", "rim_runner", "jo.alvarez@example.com", "pi_test_#{receipt.stripe_purchase_id}")
    expect(page.css("a").pluck("href")).to include(payment_receipt_path(receipt, format: :pdf), shout_outs_path, payment_terms_path)
  end

  it "downloads the receipt as a PDF attachment" do
    receipt = receipt_for(ace)
    sign_in ace

    get payment_receipt_path(receipt, format: :pdf)

    expect(response.media_type).to eq("application/pdf")
    expect(response.headers["Content-Disposition"]).to include("attachment", "#{receipt.receipt_number}.pdf")
    expect(response.body).to start_with("%PDF-")
  end

  it "hides another ace's receipt page and PDF" do
    receipt = receipt_for(create(:ace))
    sign_in ace

    get payment_receipt_path(receipt)
    expect(response).to have_http_status(:not_found)

    sign_in ace
    get payment_receipt_path(receipt, format: :pdf)
    expect(response).to have_http_status(:not_found)
  end
end
