output_buffer << Phlex::HTML.render_in(self) do |html|
  dimensions = RatingDimensions.new(ace: current_ace, rated: record)
  html.details(class: "dimension-picker", data: { controller: "dimension-suggestions", dimension_suggestions_url_value: polymorphic_path([record, :ratings], action: :suggest_dimensions) }) do
    html.summary { t(".suggestions") }
    html.div(class: "dimension-suggestions", data: { dimension_suggestions_target: "suggestions" }) do
      dimensions.defaults.each do |spectrum|
        html.button(type: "button", data: { dimension_key: spectrum.rating_dimension.key, action: "dimension-suggestions#choose" }) { spectrum.name }
      end
    end
    html.button(type: "button", data: { dimension_suggestions_target: "requestButton", action: "dimension-suggestions#suggest" }) { "Suggest for me" }
    html.p(role: "status", data: { dimension_suggestions_target: "status" })
    html.label(for: dom_id(record, :dimension_picker)) { "Choose a dimension" }
    html.select(id: dom_id(record, :dimension_picker), data: { action: "dimension-suggestions#choose" }) do
      html.option(value: "") { "Choose a dimension" }
      dimensions.catalog.each do |spectrum|
        html.option(value: spectrum.rating_dimension.key) { spectrum.name }
      end
    end
    html.p(class: "dimension-open-status", role: "status")
  end
end
