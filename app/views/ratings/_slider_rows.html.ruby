output_buffer << Phlex::HTML.render_in(self) do |html|
  if spectrums.any?
    spectrums.each do |spectrum|
      concat render "ratings/slider", record: record, spectrum: spectrum
    end
  else
    html.p(class: "empty-state-message") { "Select a spectrum to see rating sliders." }
  end
end
