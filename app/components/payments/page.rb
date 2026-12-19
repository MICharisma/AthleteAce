# frozen_string_literal: true

class Payments::Page < Feed::Page
  def view_template
    div(class: "payment-page") { yield }
  end

  def panel(title, id:, classes: "payment-panel")
    section(class: classes, aria: { labelledby: id }) do
      h2(id: id, class: "payment-heading") { title }
      yield
    end
  end

  def download(receipt, **options)
    link_to "Download PDF", payment_receipt_path(receipt, format: :pdf), **options
  end
end
