# frozen_string_literal: true

class Ratings::ScoreForm < Ratings::Form
  include Phlex::Rails::Helpers::TurboFrameTag
  register_value_helper :polymorphic_path

  def initialize(rating, spectrum, cancel:, frame: nil)
    @rating = rating
    @spectrum = spectrum
    @cancel = cancel
    @frame = frame
  end

  def view_template
    if @frame
      turbo_frame_tag(@frame) { rating_fields }
    else
      rating_fields
    end
  end

  private

  def rating_fields
    form_with model: @rating, url: destination, namespace: @frame, class: "contents", data: { controller: "rating" } do |form|
      render FormErrors.new(@rating, namespace: @frame)
      spectrum form
      score form
      field form, :notes, "Notes (Optional)", hint: "Add any additional thoughts or context for your rating" do
        form.text_area :notes, rows: 3, class: INPUT_CLASS
      end
      actions form, @cancel, save: "Save Rating"
    end
  end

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
        span(class: "rating-range-label-low") { @spectrum.low_label }
        form.range_field :value, min: scale.minimum, max: scale.maximum, step: scale.fine_step, value: value, autofocus: @frame.present? && @rating.errors.empty?,
          class: "w-full h-2 bg-gray-200 rounded-lg appearance-none cursor-pointer", data: { action: "input->rating#updateValue" }
        span(class: "rating-range-label-high") { @spectrum.high_label }
      end
      div(class: "text-center mt-2") do
        span(id: [ @frame, "rating-value" ].compact.join("_"), class: "font-bold text-lg", data: { rating_target: "value" }) { value }
      end
    end
  end
end
