# frozen_string_literal: true

class Ratings::SpectrumForm < Ratings::Form
  def initialize(spectrum)
    @spectrum = spectrum
  end

  def view_template
    form_with model: @spectrum, class: "contents" do |form|
      render FormErrors.new(@spectrum)
      field(form, :name) { form.text_field :name, class: INPUT_CLASS }
      field(form, :description) { form.text_area :description, rows: 4, class: INPUT_CLASS }
      field form, :low_label, "Label for Low Values", hint: "This label describes the negative end of the spectrum (#{Rating::SCALE.minimum})" do
        form.text_field :low_label, class: INPUT_CLASS
      end
      field form, :high_label, "Label for High Values", hint: "This label describes the positive end of the spectrum (#{Rating::SCALE.maximum})" do
        form.text_field :high_label, class: INPUT_CLASS
      end
      actions form, @spectrum.persisted? ? spectrum_path(@spectrum) : spectrums_path
    end
  end
end
