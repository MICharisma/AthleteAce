require "rails_helper"

RSpec.describe PaymentReceiptMailer do
  let(:ace) { create(:ace, email: "dana.whitfield@example.com") }

  it "confirms a wallet top-up and attaches the receipt PDF" do
    receipt = PaymentReceipt.issue_for!(create(:stripe_purchase, :paid, ace: ace, amount_cents: 2500))

    mail = described_class.receipt(receipt)

    expect(mail.to).to eq([ "dana.whitfield@example.com" ])
    expect(mail.subject).to include(receipt.receipt_number)
    [ mail.html_part, mail.text_part ].map { |part| part.decoded }.each do |body|
      expect(body).to include("$25.00", "added it to your AthleteAce credit wallet.", receipt.receipt_number, "pi_test_#{receipt.stripe_purchase_id}")
      expect(body).to include("http://example.com/receipts/#{receipt.id}", "http://example.com/wallet")
      expect(body).not_to include("reserved it for review")
    end
    attachment = mail.attachments.sole
    expect(attachment.filename).to eq("#{receipt.receipt_number}.pdf")
    expect(attachment.mime_type).to eq("application/pdf")
    expect(attachment.decoded).to start_with("%PDF-")
  end

  it "says a direct shout-out bid is reserved for review and links to the shout-out" do
    draft = create(:shout_out_draft, author: ace, target: create(:team))
    post = ShoutOutSubmission.call(draft: draft, revision: 0, bid_cents: 400, payment_method: "stripe")
    receipt = PaymentReceipt.issue_for!(create(:stripe_purchase, :paid, ace: ace, shout_out: post, amount_cents: 400))

    mail = described_class.receipt(receipt)

    [ mail.html_part, mail.text_part ].map { |part| part.decoded }.each do |body|
      expect(body).to include("$4.00", "reserved it for review on your shout-out to #{post.target_name}")
      expect(body).to include("http://example.com/shout_outs/#{post.id}")
      expect(body).not_to include("http://example.com/wallet")
    end
  end
end
