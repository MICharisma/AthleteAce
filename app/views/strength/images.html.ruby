output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div do
    html.h1(class: "font-bold text-4xl") { "Strength#images" }
    html.p { "Find me in app/views/strength/images.html.ruby" }
  end
end
