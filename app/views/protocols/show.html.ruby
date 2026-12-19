output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @protocol.name
  concat link_to "All protocols", protocols_path, class: "tool-link"
  html.header(class: "browse-header") do
    html.div do
      html.p(class: "eyebrow") { "Protocol" }
      html.h1(class: "page-title") { @protocol.name }
      if @protocol.routine || @protocol.description
        html.p { [ @protocol.routine, @protocol.description ].compact.join(" · ") }
      end
      html.p(class: "round-caption") { "Each person below connects this method with practices in their own words. Their interpretations differ and don't carry over to each other." }
    end
  end
  concat filter_links :predicate, FigureConnectionsHelper::PRACTICE_PREDICATES.map { |value, label| [ label, value ] }, @predicate, label: "Connection", base: { period: @period }
  concat filter_links :period, period_options, @period, label: "When", base: { predicate: @predicate }
  concat render "figure_connections/people", people: @people, claims_by_person: @claims_by_person, card: "practice_card",
    empty: (@predicate || @period) ? "No published connections match these filters." : "No published connections use #{@protocol.name} yet."
end
