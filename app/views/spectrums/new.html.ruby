output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "New Spectrum"
  html.div(class: "mx-auto md:w-2/3 w-full") do
    html.h1(class: "font-bold text-3xl mb-6") { "New Spectrum" }
    html.div(class: "bg-white rounded-lg shadow-md overflow-hidden p-6 mb-6") do
      html.p(class: "mb-4") { "Create a new rating spectrum to allow aces to rate players and teams on a scale from -100 to 500." }
      concat render "form", spectrum: @spectrum
    end
  end
end
