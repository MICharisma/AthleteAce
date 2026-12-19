# frozen_string_literal: true

class Ratings::ScoreForm < Ratings::Form
  register_value_helper :polymorphic_path

  def initialize(rating, spectrum, cancel:)
    @rating = rating
    @spectrum = spectrum
    @cancel = cancel
  end

  def view_template
    form_with model: @rating, url: destination, class: "contents", data: { controller: "rating" } do |form|
      render FormErrors.new(@rating)
      spectrum form
      score form
      field form, :notes, "Notes (Optional)", hint: "Add any additional thoughts or context for your rating" do
        form.text_area :notes, rows: 3, class: INPUT_CLASS
      end
      actions form, @cancel, save: "Save Rating"
    end
  end

  private

  def destination
    @rating.persisted? ? rating_path(@rating) : polymorphic_path([ @rating.rated, :ratings ])
  end

  def spectrum(form)
    form.hidden_field :spectrum_id, value: @spectrum.id
    div(class: "my-5") do
      h2(class: "font-semibold text-xl mb-2") { @spectrum.name }
      p(class: "text-gray-600 mb-4") { @spectrum.description }
    end
  end

  def score(form)
    scale = Rating::SCALE
    value = @rating.value || scale.neutral_value
    field form, :value, "Your Rating (#{scale.minimum} to #{scale.maximum})" do
      div(class: "flex items-center space-x-4 mt-2") do
        span(class: "text-red-500 text-sm") { @spectrum.low_label }
        form.range_field :value, min: scale.minimum, max: scale.maximum, step: scale.fine_step, value: value,
          class: "w-full h-2 bg-gray-200 rounded-lg appearance-none cursor-pointer", data: { action: "input->rating#updateValue" }
        span(class: "text-green-500 text-sm") { @spectrum.high_label }
      end
      div(class: "text-center mt-2") do
        span(id: "rating-value", class: "font-bold text-lg", data: { rating_target: "value" }) { value }
      end
    end
  end
end
