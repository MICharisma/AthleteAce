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
    url = polymorphic_path([ @record, :ratings ], action: :suggest_dimensions)
    details(class: "dimension-picker", data: { controller: "dimension-suggestions", dimension_suggestions_url_value: url }) do
      summary { t(".suggestions") }
      suggestions dimensions.defaults
      choices dimensions.catalog
      p(class: "dimension-open-status", role: "status")
    end
  end

  private

  def suggestions(defaults)
    div(class: "dimension-suggestions", data: { dimension_suggestions_target: "suggestions" }) do
      defaults.each do |spectrum|
        button(type: "button", data: { dimension_key: spectrum.rating_dimension.key, action: "dimension-suggestions#choose" }) { spectrum.name }
      end
    end
    button(type: "button", data: { dimension_suggestions_target: "requestButton", action: "dimension-suggestions#suggest" }) { "Suggest for me" }
    p(role: "status", data: { dimension_suggestions_target: "status" })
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
