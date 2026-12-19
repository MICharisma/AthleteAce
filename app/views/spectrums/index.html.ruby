content_for :title, "Spectrums"

output_buffer << Ratings::Page.new.render_in(self) do |page|
  page.browse_header "Rating Spectrums" do
    page.link_to "New Spectrum", new_spectrum_path, class: "tool-button" if ace_signed_in?
  end
  page.render Ratings::SpectrumList.new(spectrums: @spectrums, totals: @totals, personal_counts: @personal_counts)
end
