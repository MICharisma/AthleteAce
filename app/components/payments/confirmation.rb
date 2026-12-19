# frozen_string_literal: true

class Payments::Confirmation < Payments::Page
  register_output_helper :mail_to

  ICONS = { "paid" => "check", "pending" => "history", "expired" => "info-circle" }.freeze

  def receipt(receipt, &)
    confirmation "paid", receipt.receipt_number, number_to_currency(receipt.amount),
      id: "payment-receipt-title", paid_at: receipt.issued_at, &
  end

  def checkout(purchase, &)
    confirmation purchase.status, t("stripe_purchases.show.#{purchase.status}"), usd(purchase.amount_cents),
      id: "payment-status-title", &
  end

  def totals(receipt)
    p { receipt.snapshot["line_item_description"] }
    amount = number_to_currency(receipt.amount)
    render Payments::Breakdown.new do |lines|
      lines.line "Subtotal", amount
      lines.line "Tax", number_to_currency(0)
      lines.line "Total paid (#{receipt.currency.upcase})", amount
    end
  end

  def billing(snapshot)
    render Payments::Breakdown.new do |lines|
      lines.line "Billed to", snapshot["buyer_username"]
      lines.line "Email", snapshot["buyer_email"]
      lines.line "Stripe payment", snapshot["stripe_payment_intent_id"]
    end
    p(class: "payment-note") { snapshot["tax_statement"] }
    p(class: "payment-note") do
      plain "#{snapshot['legal_entity_name']} · #{snapshot['business_address']} · "
      mail_to snapshot["billing_email"]
    end
    p(class: "payment-note") do
      plain "Purchased under the "
      link_to "payment terms", payment_terms_path
      plain ", version #{snapshot['terms_version']}."
    end
  end

  def credited(purchase)
    p { "The full amount has been credited#{' and reserved for your shout-out' if purchase.shout_out}." }
    if (receipt = purchase.payment_receipt)
      p(class: "payment-note") do
        plain "Receipt "
        strong { receipt.receipt_number }
      end
      div(class: "payment-actions") do
        link_to "View receipt", payment_receipt_path(receipt), class: "tool-button"
        download receipt, class: "tool-button"
      end
    end
  end

  def resume_checkout(purchase)
    div(class: "payment-actions") do
      button_to "Resume Stripe checkout", pay_stripe_purchase_path(purchase), class: "game-button",
        disabled: !StripeCheckout.configured?, data: { turbo: false }
      link_to "Refresh status", stripe_purchase_path(purchase), class: "tool-button"
      link_to "Your shout-out", shout_out_path(purchase.shout_out), class: "tool-link" if purchase.shout_out
    end
  end

  def return_links(shout_out)
    div(class: "payment-actions") do
      if shout_out
        link_to "Your shout-out", shout_out_path(shout_out), class: "game-button"
      else
        link_to "Credit wallet", wallet_path, class: "game-button"
      end
      yield if block_given?
    end
  end

  private

  def confirmation(status, title, amount, id:, paid_at: nil)
    section(class: "payment-panel payment-receipt", data: { status: status }, aria: { labelledby: id }) do
      div(class: "payment-receipt-summary") do
        span(class: "payment-status-icon") { icon ICONS.fetch(status), size: 26 }
        h2(id: id, class: "payment-heading") { title }
        p(class: "payment-amount") { amount }
        p(class: "payment-note") { "Paid #{paid_at.utc.strftime('%B %-d, %Y at %H:%M UTC')}" } if paid_at
      end
      div(class: "payment-receipt-details") { yield }
    end
  end
end
