output_buffer << Phlex::HTML.render_in(self) do |html|
  if ace
    html.div(class: "content-attribution") do
      html.p(class: "eyebrow") { "Created by" }
      concat ace_identity ace
    end
  end
end
