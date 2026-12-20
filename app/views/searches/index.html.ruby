content_for :title, "Search"

output_buffer << ResultsFrame.render_in(self) do |html|
  html.section(class: "search-page") do
    html.h1(class: "page-title") { "Search" }
    html.render Searches::Form.new(query: @search.query)
    html.div(class: "search-results", role: "listbox", "aria-label": "Search results") { html.render @results }
  end
end
