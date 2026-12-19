output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @practice.name
  concat link_to "All practices", practices_path, class: "tool-link"
  html.header(class: "browse-header") do
    html.div do
      html.p(class: "eyebrow") { "Practice" }
      html.h1(class: "page-title") { @practice.name }
      if @practice.description
        html.p { @practice.description }
      end
      html.p(class: "round-caption") do
        html.plain "People whose own sourced associations name "
        concat @practice.name.downcase
        html.plain ", with the protocol they connect it to."
      end
    end
  end
  concat filter_links :predicate, FigureConnectionsHelper::PRACTICE_PREDICATES.map { |value, label| [ label, value ] }, @predicate, label: "Connection", base: { period: @period }
  concat filter_links :period, period_options, @period, label: "When", base: { predicate: @predicate }
  concat render "figure_connections/people", people: @people, claims_by_person: @claims_by_person, card: "practice_card",
    empty: (@predicate || @period) ? "No published connections match these filters." : "No published connections name #{@practice.name} yet."
end
