output_buffer << Phlex::HTML.render_in(self) do |html|
  counts = { "businesses" => [ figure.figure_business_relationships.published.count, "business connection" ],
    "practices" => [ figure.figure_practice_relationships.published.count, "practice" ],
    "values" => [ figure.attributed_statements.published.count, "statement" ] }.select { |_anchor, (count, _label)| count.positive? }
  if counts.any?
    html.p(class: "connection-preview") do
      html.plain "Sourced: "
      concat safe_join(counts.map { |anchor, (count, label)| link_to pluralize(count, label), figure_path(figure, anchor: anchor), class: "tool-link" }, " · ")
    end
  end
end
