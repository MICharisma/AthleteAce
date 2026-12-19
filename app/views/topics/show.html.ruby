output_buffer << FigureConnections::Catalog.render_in(self) do |page|
  page.topic @topic
  page.people @people, @claims_by_person, @pagy, empty: "No published statements on #{@topic.name} yet."
end
