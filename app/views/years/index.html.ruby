output_buffer << ResultsFrame.render_in(self) do |html|
  content_for :title, "Years"
  concat browse_header "Years"
  concat(index_collection "years" do
    @years.each do |year|
      concat(index_record year do
        concat link_to year.name, year, class: "identity-name"
        html.whitespace
        html.span(class: "record-metadata") { pluralize(year.seasons.count, "season") }
      end)
    end
  end)
  concat browse_empty @years, "Years"
  concat raw(@pagy.series_nav) if @pagy.pages > 1
end
