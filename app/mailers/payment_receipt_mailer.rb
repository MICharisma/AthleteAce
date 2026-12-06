class PaymentReceiptMailer < ApplicationMailer
  def receipt(payment_receipt)
    @receipt = payment_receipt
    return unless @receipt.ace.email.present?

    attachments["#{@receipt.receipt_number}.pdf"] = { mime_type: "application/pdf", content: PaymentReceiptPdf.call(@receipt) }
    mail to: @receipt.ace.email, subject: "Payment received: #{@receipt.receipt_number}"
  end
end
