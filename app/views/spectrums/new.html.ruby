content_for :title, "New Spectrum"

output_buffer << Ratings::Editor.new("New Spectrum").render_in(self) do |page|
  page.p(class: "mb-4") { "Create a new rating spectrum to allow aces to rate players and teams on a scale from #{Rating::SCALE.minimum} to #{Rating::SCALE.maximum}." }
  page.render Ratings::SpectrumForm.new(@spectrum)
end
