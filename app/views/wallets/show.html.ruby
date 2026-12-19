output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Credit wallet"
  html.div(class: "payment-page") do
    concat(browse_header "Credit wallet", eyebrow: "Feed" do
      concat link_to "My shout-outs", shout_outs_path, class: "tool-button"
      concat link_to "Payment receipts", payment_receipts_path, class: "tool-button"
    end)
    html.div(class: "wallet-layout") do
      html.section(class: "wallet-balance", aria: { labelledby: "wallet-balance-title" }) do
        html.div(class: "wallet-balance-heading") do
          html.h2(id: "wallet-balance-title", class: "eyebrow") { "Your credit" }
          concat icon "bolt", size: 25
        end
        html.dl do
          html.div(class: "wallet-available") do
            html.dt { t(".available") }
            html.dd(class: "payment-amount") { number_to_currency(@account.available_cents / 100.to_d) }
          end
          html.div(class: "wallet-reserved") do
            html.dt { t(".reserved") }
            html.dd { number_to_currency(@account.reserved_cents / 100.to_d) }
          end
        end
        html.p(class: "wallet-balance-note") { "Every dollar you pay buys one dollar of credit. Processing fees do not reduce your balance. Rejected or removed shout-outs return their full bid here." }
      end
      html.section(class: "payment-panel", aria: { labelledby: "wallet-purchase-title" }) do
        html.h2(id: "wallet-purchase-title", class: "payment-heading") { "Buy credit" }
        html.p(class: "payment-note") { t("public_pages.fan_credit") }
        concat(form_with url: wallet_path, method: :post, class: "payment-fields", data: { turbo: false } do |form|
          concat form.hidden_field :request_key, value: SecureRandom.uuid
          html.div(class: "payment-field", data: { controller: "payment-amount" }) do
            concat form.label :amount, "Credit to buy (USD)"
            concat form.number_field :amount, min: "0.50", max: "999999.99", step: "0.01", required: true, placeholder: "0.00",
              class: "account-input payment-amount-input", aria: { describedby: "wallet-minimum" },
              data: { payment_amount_target: "amount", action: "input->payment-amount#syncSuggestions" }
            concat render "shared/payment_suggestions", amounts_cents: @suggested_amounts_cents, field_id: form.field_id(:amount)
            html.p(id: "wallet-minimum", class: "payment-note") { "Stripe charges must be at least $0.50. You can spend credit in smaller amounts." }
          end
          concat(button_tag type: "submit", class: "game-button payment-submit", disabled: !StripeCheckout.configured? do
            concat icon "lock", size: 18
            html.span { "Buy credit with Stripe" }
          end)
          html.p(class: "payment-note") do
            html.plain "By paying with Stripe, you agree to the "
            concat link_to "Payment & refund terms", payment_terms_path, class: "tool-link"
            html.plain "."
          end
          html.p(class: "payment-note") { "Stripe payments are not configured yet." } unless StripeCheckout.configured?
        end)
      end
      html.section(class: "payment-panel wallet-activity", aria: { labelledby: "wallet-history-title" }) do
        html.h2(id: "wallet-history-title", class: "payment-heading") { "Credit history" }
        if @entries.any?
          html.ul(class: "wallet-history") do
            @entries.each do |entry|
              html.li do
                html.div do
                  html.strong { entry.kind.humanize }
                  html.time(datetime: entry.created_at.iso8601, class: "payment-note") { "#{time_ago_in_words(entry.created_at)} ago" }
                end
                html.dl(class: "wallet-changes") do
                  { available: entry.available_delta, reserved: entry.reserved_delta }.each do |balance, delta|
                    html.div do
                      html.dt { t(".activity.#{balance}") }
                      html.dd(data: { positive: delta.positive?.to_s }) { number_to_currency(delta / 100.to_d, format: delta.positive? ? "+%u%n" : "%u%n") }
                    end
                  end
                end
              end
            end
          end
          concat raw(@pagy.series_nav) if @pagy.pages > 1
        else
          html.p(class: "wallet-empty payment-note") { "No credit activity yet." }
        end
      end
    end
  end
end
