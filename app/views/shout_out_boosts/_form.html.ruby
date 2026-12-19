output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(form_with url: shout_out_shout_out_boosts_path(post), class: "payment-form" do |form|
    concat form.hidden_field :request_key, value: SecureRandom.uuid
    html.div(data: { controller: "payment-amount" }) do
      concat form.label :amount, amount_label
      concat form.number_field :amount, min: "0.01", step: "0.01", required: true, class: "account-input",
        data: { payment_amount_target: "amount", action: "input->payment-amount#syncSuggestions" }
      concat render "shared/payment_suggestions", amounts_cents: suggested_boost_amounts(available_cents), field_id: form.field_id(:amount)
      concat render "shared/shout_out_reach_estimate", post: post
    end
    concat form.submit submit_label, class: "game-button"
  end)
end
