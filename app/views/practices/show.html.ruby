output_buffer << FigureConnections::Catalog.new(predicate: @predicate, period: @period).render_in(self) do |page|
  page.practice @practice
  page.practice_filters
  page.people @people, @claims_by_person, @pagy, empty: "No published connections name #{@practice.name} yet."
end
