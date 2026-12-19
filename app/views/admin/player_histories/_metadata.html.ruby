output_buffer << Phlex::HTML.render_in(self) do |html|
  html.details do
    html.summary { "Source and details" }
    html.p do
      html.plain "Source: "
      concat source.to_json
    end
    html.p do
      html.plain "Details: "
      concat details.to_json
    end
  end
end
