content_for :title, "Edit Spectrum"

output_buffer << Ratings::Editor.new("Edit Spectrum").render_in(self) do |page|
  page.render Ratings::SpectrumForm.new(@spectrum)
end
