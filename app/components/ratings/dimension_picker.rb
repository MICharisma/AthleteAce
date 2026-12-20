# frozen_string_literal: true

class Ratings::DimensionPicker < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID
  register_value_helper :current_ace
  register_value_helper :polymorphic_path

  def initialize(record, summary)
    @record = record
    @summary = summary
  end

  def view_template
    dimensions = RatingDimensions.new(ace: current_ace, rated: @record, summary: @summary)
    render SharedRatings::DimensionPicker.new(
      id: dom_id(@record, :dimension_picker), disclosure: t(".suggestions"),
      url: polymorphic_path([ @record, :ratings ], action: :suggest_dimensions),
      suggestions: dimensions.default_choices
    ) do
      dimensions.catalog.each do |spectrum|
        option(value: spectrum.rating_dimension.key) { spectrum.name }
      end
    end
  end
end
