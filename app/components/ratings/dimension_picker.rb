# frozen_string_literal: true

class Ratings::DimensionPicker < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID
  register_value_helper :current_ace
  register_value_helper :polymorphic_path

  def initialize(record)
    @record = record
  end

  def view_template
    dimensions = RatingDimensions.new(ace: current_ace, rated: @record)
    details(class: "dimension-picker", data: suggestion_controls) do
      summary { t(".suggestions") }
      render SharedRatings::SuggestionButtons.new(dimensions.default_choices)
      choices dimensions.catalog
      p(class: "dimension-open-status", role: "status")
    end
  end

  private

  def suggestion_controls
    url = polymorphic_path([ @record, :ratings ], action: :suggest_dimensions)
    { controller: "dimension-suggestions", dimension_suggestions_url_value: url }
  end

  def choices(catalog)
    label(for: dom_id(@record, :dimension_picker)) { "Choose a dimension" }
    select(id: dom_id(@record, :dimension_picker), data: { action: "dimension-suggestions#choose" }) do
      option(value: "") { "Choose a dimension" }
      catalog.each do |spectrum|
        option(value: spectrum.rating_dimension.key) { spectrum.name }
      end
    end
  end
end
