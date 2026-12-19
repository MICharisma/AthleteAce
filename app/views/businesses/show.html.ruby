output_buffer << FigureConnections::Catalog.new(predicate: @predicate, period: @period).render_in(self) do |page|
  page.business @business
  page.business_filters
  page.people @people, @claims_by_person, @pagy, empty: "No published connections to #{@business.name} yet."
end
