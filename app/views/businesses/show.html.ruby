output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @business.name
  concat link_to "All businesses", businesses_path, class: "tool-link"
  html.header(class: "browse-header") do
    html.div do
      html.p(class: "eyebrow") { "Business" }
      html.h1(class: "page-title") { @business.name }
      html.p do
        concat [ ("Founded #{@business.founded_year}" if @business.founded_year), @business.description ].compact.join(" · ")
      end
      if @business.url.present?
        concat external_link_to @business.url, class: "tool-link", rel: "noopener noreferrer nofollow"
      end
      concat render "figure_connections/catalog_notice"
    end
  end
  concat filter_links :predicate, FigureConnectionsHelper::BUSINESS_PREDICATES.map { |value, label| [ label, value ] }, @predicate, label: "Relationship", base: { period: @period }
  concat filter_links :period, period_options, @period, label: "When", base: { predicate: @predicate }
  concat render "figure_connections/people", people: @people, claims_by_person: @claims_by_person, card: "business_card",
    empty: (@predicate || @period) ? "No published connections match these filters." : "No published connections to #{@business.name} yet."
end
