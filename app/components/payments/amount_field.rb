# frozen_string_literal: true

class Payments::AmountField < ApplicationComponent
  def initialize(form, label, name: :amount, min: "0.01", suggestions: [], compact: false, **options)
    @form = form
    @label = label
    @name = name
    @min = min
    @suggestions = suggestions
    @compact = compact
    @options = options
  end

  def view_template
    div(class: ("payment-field" unless @compact), data: { controller: "payment-amount" }) do
      @form.label @name, @label
      @form.number_field @name, min: @min, step: "0.01", required: true,
        class: (@compact ? "account-input" : "account-input payment-amount-input"),
        data: { payment_amount_target: "amount", action: "input->payment-amount#syncSuggestions" }, **@options
      suggestions @form.unwrap.field_id(@name) if @suggestions.any?
      yield
    end
  end

  private

  def suggestions(field_id)
    div(class: "payment-suggestions", hidden: true, data: { payment_amount_target: "suggestions" }) do
      @suggestions.each do |cents|
        amount = cents / 100.to_d
        precision = (cents % 100).zero? ? 0 : 2
        button(type: "button", class: "tool-button",
          value: Kernel.format("%.#{precision}f", amount), aria: { controls: field_id, pressed: "false" },
          data: { action: "payment-amount#choose", payment_amount_target: "suggestion" }) { number_to_currency(amount, precision: precision) }
      end
    end
  end
end
