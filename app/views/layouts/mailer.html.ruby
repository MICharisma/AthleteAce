output_buffer << Phlex::HTML.render_in(self) do |html|
  html.doctype
  html.html do
    html.head do
      html.meta(charset: "utf-8")
    end
    html.body { yield }
  end
end
