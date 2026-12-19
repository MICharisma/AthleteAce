output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Search"
  html.section(class: "search-page") do
    html.h1(class: "page-title") { "Search" }
    concat(form_with url: search_path, method: :get, class: "search-form" do |form|
      concat form.hidden_field :side, value: current_side
      concat form.label :q, shell_search_placeholder
      concat form.search_field :q, value: @search.query, required: true, maxlength: 80
      concat form.submit "Search", class: "tool-button"
    end)
    html.div(class: "search-results", role: "listbox", "aria-label": "Search results") { render "results" }
  end
end
