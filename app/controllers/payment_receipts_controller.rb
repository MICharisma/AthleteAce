class PaymentReceiptsController < ApplicationController
  before_action :authenticate_ace!
  before_action { response.headers["Cache-Control"] = "private, no-store" }

  def index
    @pagy, @receipts = pagy(current_ace.payment_receipts.order(issued_at: :desc, sequence_number: :desc))
  end

  def show
    @receipt = current_ace.payment_receipts.find(params[:id])
    respond_to do |format|
      format.html
      format.pdf do
        send_data PaymentReceiptPdf.call(@receipt), filename: "#{@receipt.receipt_number}.pdf", type: "application/pdf", disposition: :attachment
      end
    end
  end
end
