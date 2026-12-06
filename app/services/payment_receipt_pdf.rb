require "prawn"

# Renders a receipt from its stored snapshot alone, so a reissued PDF matches
# the one sent at payment time even after billing settings change.
class PaymentReceiptPdf
  INK = "1E293B".freeze
  MUTED = "64748B".freeze
  RULE = "CBD5E1".freeze
  LABEL_WIDTH = 150

  Prawn::Fonts::AFM.hide_m17n_warning = true

  def self.call(receipt)
    new(receipt).render
  end

  def initialize(receipt)
    @receipt = receipt
    @snapshot = receipt.snapshot
  end

  def render
    Prawn::Document.new(page_size: "LETTER", margin: 54, info: { Title: printable("Payment Receipt #{@receipt.receipt_number}"), Creator: "AthleteAce" }) do |pdf|
      pdf.font "Helvetica"
      pdf.fill_color INK
      header pdf
      section pdf, "Receipt", [
        [ "Receipt number", @receipt.receipt_number ],
        [ "Issued", issued_at.strftime("%B %-d, %Y at %H:%M UTC") ],
        [ "Purchase type", { "shout_out_bid" => "Shout-out bid credit", "credit_top_up" => "Credit top-up" }.fetch(@snapshot["kind"]) ]
      ]
      section pdf, "Billed to", [ [ "Username", @snapshot["buyer_username"] ], [ "Email", @snapshot["buyer_email"] ] ]
      line_items pdf
      section pdf, "Payment", [ [ "Method", "Card payment through Stripe" ], [ "Stripe PaymentIntent", @snapshot["stripe_payment_intent_id"] ] ]
      footer pdf
    end.render
  end

  private

  def header(pdf)
    pdf.text printable(@snapshot["legal_entity_name"]), size: 18, style: :bold
    pdf.text printable(@snapshot["business_address"]), size: 9, color: MUTED, leading: 2
    pdf.text printable(@snapshot["billing_email"]), size: 9, color: MUTED
    pdf.move_down 22
    pdf.text "Payment Receipt", size: 26, style: :bold
    pdf.text "Paid #{money @receipt.amount_cents} #{currency}", size: 12, color: MUTED
    rule pdf
  end

  def section(pdf, title, rows)
    pdf.text title.upcase, size: 8, style: :bold, color: MUTED, character_spacing: 1
    pdf.move_down 6
    rows.each { |label, value| row pdf, label, value }
    rule pdf
  end

  def row(pdf, label, value)
    top = pdf.cursor
    pdf.text_box label, at: [ 0, top ], width: LABEL_WIDTH, size: 10, color: MUTED
    pdf.bounding_box [ LABEL_WIDTH, top ], width: pdf.bounds.width - LABEL_WIDTH do
      pdf.text printable(value.presence || "Not recorded"), size: 10
    end
    pdf.move_down 5
  end

  def line_items(pdf)
    pdf.text "PURCHASE", size: 8, style: :bold, color: MUTED, character_spacing: 1
    pdf.move_down 6
    amount_row pdf, printable(@snapshot["line_item_description"]), money(@receipt.amount_cents)
    pdf.move_down 6
    amount_row pdf, "Subtotal", money(@receipt.amount_cents), color: MUTED
    amount_row pdf, "Tax", money(0), color: MUTED
    pdf.move_down 4
    amount_row pdf, "Total paid (#{currency})", money(@receipt.amount_cents), style: :bold, size: 13
    rule pdf
  end

  def amount_row(pdf, label, amount, size: 10, **options)
    top = pdf.cursor
    width = pdf.bounds.width
    pdf.bounding_box [ 0, top ], width: width - 120 do
      pdf.text label, size: size, **options
    end
    after_label = pdf.cursor
    pdf.text_box amount, at: [ width - 120, top ], width: 120, align: :right, size: size, **options
    pdf.move_cursor_to [ after_label, top - size - 4 ].min
    pdf.move_down 3
  end

  def footer(pdf)
    [ @snapshot["tax_statement"],
      "Credit purchases are governed by the AthleteAce payment terms, version #{@snapshot['terms_version']}.",
      "Questions about this receipt: #{@snapshot['billing_email']}" ].each do |line|
      pdf.text printable(line), size: 9, color: MUTED, leading: 2
      pdf.move_down 3
    end
  end

  def rule(pdf)
    pdf.move_down 12
    pdf.stroke_color RULE
    pdf.line_width 0.75
    pdf.stroke_horizontal_rule
    pdf.move_down 14
  end

  def issued_at
    Time.iso8601(@snapshot["issued_at"]).utc
  end

  def currency
    @receipt.currency.upcase
  end

  def money(cents)
    ActiveSupport::NumberHelper.number_to_currency cents / 100.to_d
  end

  # The built-in PDF fonts cover Windows-1252 only. Keep what they can draw and
  # transliterate the rest so a name with other scripts or emoji still renders.
  def printable(value)
    value.to_s.each_char.map do |char|
      char.encode(Encoding::Windows_1252, undef: :replace, replace: "").empty? ? I18n.transliterate(char) : char
    end.join
  end
end
