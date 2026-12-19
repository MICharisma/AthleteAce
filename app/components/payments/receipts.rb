# frozen_string_literal: true

class Payments::Receipts < Payments::Page
  include Phlex::Rails::Helpers::DOMID
  register_value_helper :l

  def listing(receipts, pagy)
    panel "Your receipts", id: "payment-receipts-title" do
      if receipts.any?
        ul(class: "wallet-history") { receipts.each { |receipt| listing_row receipt } }
        pagination pagy
      else
        p(class: "wallet-empty payment-note") { "No receipts yet. A receipt appears here after Stripe confirms each payment." }
      end
    end
  end

  private

  def listing_row(receipt)
    li(id: dom_id(receipt, :listing_for)) do
      div do
        strong { link_to receipt.receipt_number, payment_receipt_path(receipt) }
        p(class: "payment-note") { receipt.snapshot["line_item_description"] }
        time(datetime: receipt.issued_at.iso8601, class: "payment-note") { l receipt.issued_at.to_date, format: :long }
      end
      render Payments::Breakdown.new("wallet-changes") do |lines|
        lines.line "Paid", number_to_currency(receipt.amount)
        lines.line("Receipt") { download receipt }
      end
    end
  end
end
