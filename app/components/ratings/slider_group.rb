# frozen_string_literal: true

class Ratings::SliderGroup < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID
  register_value_helper :current_ace
  register_value_helper :polymorphic_path
  register_value_helper :rating_rows_id

  def initialize(record, spectrums)
    @record = record
    @spectrums = spectrums
  end

  def view_template
    return unless @record.is_ratable?

    view_context.content_for(:rating_sliders, "1") unless view_context.content_for?(:rating_sliders)
    div(class: "rating-container") do
      div(id: dom_id(@record, :rating_slider_group), class: "rating-slider-group-container", data: controls) do
        div(id: rating_rows_id(@record)) { render Ratings::Sliders.new(@record, @spectrums) }
        render Ratings::DimensionPicker.new(@record) if current_ace
      end
    end
  end

  private

  def controls
    {
      controller: "rating-slider",
      action: "dimension-suggestions:select->rating-slider#openDimension",
      rating_spectrum_url: polymorphic_path([ @record, :ratings ], action: :for_spectrums)
    }
  end
end
