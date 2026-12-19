output_buffer << FigureConnections::Catalog.new(predicate: @predicate, period: @period).render_in(self) do |page|
  page.protocol @protocol
  page.practice_filters
  page.people @people, @claims_by_person, @pagy, empty: "No published connections use #{@protocol.name} yet."
end
