output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div(id: (dom_id federation).to_s, class: "w-full sm:w-auto my-5 space-y-5") do
    html.div do
      html.strong(class: "block font-medium mb-1") { "Name:" }
      concat federation.name
    end
    html.div do
      html.strong(class: "block font-medium mb-1") { "Abbreviation:" }
      concat federation.abbreviation
    end
    html.div do
      html.strong(class: "block font-medium mb-1") { "Description:" }
      concat federation.description
    end
    html.div do
      html.strong(class: "block font-medium mb-1") { "Url:" }
      concat federation.url
    end
    html.div do
      html.strong(class: "block font-medium mb-1") { "Logo url:" }
      concat federation.logo_url
    end
  end
end
