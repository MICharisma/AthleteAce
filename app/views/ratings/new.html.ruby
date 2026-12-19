title = "Rate #{@rated.name}"
content_for :title, title

output_buffer << Ratings::Editor.new(title).render_in(self) do |page|
  page.about @rated
  if @spectrum
    page.rating_form @rating, @spectrum, heading: "Rate on #{@spectrum.name}", cancel: polymorphic_path(@rated)
  else
    page.choose_spectrum @rated, @spectrums
  end
end
