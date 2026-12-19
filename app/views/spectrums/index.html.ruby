output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Spectrums"
  html.div(class: "w-full") do
    concat(browse_header "Rating Spectrums" do
      if ace_signed_in?
        concat link_to "New Spectrum", new_spectrum_path, class: "tool-button"
      end
    end)
    concat browse_empty @spectrums, "Spectrums"
    html.div(class: "grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6") do
      @spectrums.each do |spectrum|
        html.div(class: "catalog-record") do
          html.div(class: "p-6") do
            html.h2(class: "text-xl font-bold mb-2") { link_to spectrum.name, spectrum, class: "hover:text-accent-text" }
            html.p(class: "text-ink-2 mb-4") { spectrum.description }
            html.div(class: "flex justify-between text-sm mb-4") do
              html.span(class: "text-red-500") { spectrum.low_label }
              html.whitespace
              html.span(class: "text-green-500") { spectrum.high_label }
            end
            html.div(class: "flex justify-between items-center mt-4") do
              concat link_to "You have " + pluralize(current_ace.ratings.by_spectrum(spectrum).count, "rating"), spectrum, class: "text-accent-text hover:text-ink" if ace_signed_in?
              concat link_to "Total is " + pluralize(spectrum.ratings.count, "rating"), [spectrum, :ratings], class: "text-accent-text hover:text-ink"
            end
          end
        end
      end
    end
  end
end
