content_for :title, "Businesses"

output_buffer << FigureConnections::Directory.new(@people_counts).render_in(self) do |directory|
  directory.heading "Businesses", @pagy.count, "business", suffix: " with sourced connections"
  directory.introduction "Businesses, foundations, schools and similar institutions connected to people in sports by reviewed sources."
  concat filter_links :predicate, FigureConnectionsHelper::BUSINESS_PREDICATES.map { |value, label| [ label, value ] }, @predicate, label: "Relationship"

  empty = @predicate ? "No businesses have a sourced #{FigureConnectionsHelper::BUSINESS_PREDICATES[@predicate].downcase} connection yet." : "No sourced business connections have been recorded yet."
  directory.entries @businesses, empty: empty, pagy: @pagy do |business|
    directory.entry business, business_path(business, predicate: @predicate), detail: ("founded #{business.founded_year}" if business.founded_year)
  end
end
