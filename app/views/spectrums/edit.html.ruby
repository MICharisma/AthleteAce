output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Edit Spectrum"
  html.div(class: "mx-auto md:w-2/3 w-full") do
    html.h1(class: "font-bold text-3xl mb-6") { "Edit Spectrum" }
    html.div(class: "bg-white rounded-lg shadow-md overflow-hidden p-6 mb-6") { render "form", spectrum: @spectrum }
  end
end
