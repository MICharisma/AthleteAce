output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Businesses"
  concat(browse_header "Businesses" do
    html.span(class: "round-caption") do
      concat pluralize @pagy.count, "business"
      html.plain " with sourced connections"
    end
  end)
  html.p(class: "round-caption") { "Businesses, foundations, schools and similar institutions connected to people in sports by reviewed sources." }
  concat filter_links :predicate, FigureConnectionsHelper::BUSINESS_PREDICATES.map { |value, label| [ label, value ] }, @predicate, label: "Relationship"
  if @businesses.empty?
    html.section(class: "round-panel") do
      html.p { @predicate ? "No businesses have a sourced #{FigureConnectionsHelper::BUSINESS_PREDICATES[@predicate].downcase} connection yet." : "No sourced business connections have been recorded yet." }
    end
  else
    html.ul(class: "wallet-history") do
      @businesses.each do |business|
        html.li do
          concat link_to business.name, business_path(business, predicate: @predicate)
          html.whitespace
          html.span(class: "round-caption") do
            html.plain "· "
            concat pluralize @people_counts.fetch(business.id), "person"
            concat " · founded #{business.founded_year}" if business.founded_year
          end
        end
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
