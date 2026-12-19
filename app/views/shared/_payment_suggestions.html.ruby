output_buffer << Phlex::HTML.render_in(self) do |html|
  if amounts_cents.any?
    html.div(class: "payment-suggestions", hidden: true, data: { payment_amount_target: "suggestions" }) do
      amounts_cents.each do |cents|
        amount = cents / 100.to_d
        precision = (cents % 100).zero? ? 0 : 2
        html.button(type: "button", class: "tool-button",
          value: format("%.#{precision}f", amount), aria: { controls: field_id, pressed: "false" },
          data: { action: "payment-amount#choose", payment_amount_target: "suggestion" }) { number_to_currency(amount, precision: precision) }
      end
    end
  end
end
