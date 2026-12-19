# frozen_string_literal: true

class Payments::Wallet < Payments::Page
  include Phlex::Rails::Helpers::FormWith
  register_output_helper :button_tag
  register_value_helper :time_ago_in_words

  def balance(account)
    section(class: "wallet-balance", aria: { labelledby: "wallet-balance-title" }) do
      div(class: "wallet-balance-heading") do
        h2(id: "wallet-balance-title", class: "eyebrow") { "Your credit" }
        icon "bolt", size: 25
      end
      dl do
        div(class: "wallet-available") do
          dt { t("wallets.show.available") }
          dd(class: "payment-amount") { usd account.available_cents }
        end
        div(class: "wallet-reserved") do
          dt { t("wallets.show.reserved") }
          dd { usd account.reserved_cents }
        end
      end
      p(class: "wallet-balance-note") { "Every dollar you pay buys one dollar of credit. Processing fees do not reduce your balance. Rejected or removed shout-outs return their full bid here." }
    end
  end

  def buy_credit(suggestions)
    panel "Buy credit", id: "wallet-purchase-title" do
      p(class: "payment-note") { t("public_pages.fan_credit") }
      form_with url: wallet_path, method: :post, class: "payment-fields", data: { turbo: false } do |form|
        form.hidden_field :request_key, value: SecureRandom.uuid
        render Payments::AmountField.new(form, "Credit to buy (USD)", suggestions: suggestions, min: "0.50",
          max: "999999.99", placeholder: "0.00", aria: { describedby: "wallet-minimum" }) do
          p(id: "wallet-minimum", class: "payment-note") { "Stripe charges must be at least $0.50. You can spend credit in smaller amounts." }
        end
        checkout_button
      end
    end
  end

  def history(entries, pagy)
    panel "Credit history", id: "wallet-history-title", classes: "payment-panel wallet-activity" do
      if entries.any?
        render AccountHistory.new(entries, pagy: pagy) do |entry|
          div do
            strong { entry.kind.humanize }
            time(datetime: entry.created_at.iso8601, class: "payment-note") { "#{time_ago_in_words(entry.created_at)} ago" }
          end
          changes entry
        end
      else
        p(class: "wallet-empty payment-note") { "No credit activity yet." }
      end
    end
  end

  private

  def checkout_button
    button_tag type: "submit", class: "game-button payment-submit", disabled: !StripeCheckout.configured? do
      icon "lock", size: 18
      span { "Buy credit with Stripe" }
    end
    p(class: "payment-note") do
      plain "By paying with Stripe, you agree to the "
      link_to t("public_pages.payment_terms.link"), payment_terms_path, class: "tool-link"
      plain "."
    end
    p(class: "payment-note") { "Stripe payments are not configured yet." } unless StripeCheckout.configured?
  end

  def changes(entry)
    render Payments::Breakdown.new("wallet-changes") do |lines|
      { available: entry.available_delta, reserved: entry.reserved_delta }.each do |balance, delta|
        amount = number_to_currency(delta / 100.to_d, format: delta.positive? ? "+%u%n" : "%u%n")
        lines.line t("wallets.show.activity.#{balance}"), amount, data: { positive: delta.positive?.to_s }
      end
    end
  end
end
