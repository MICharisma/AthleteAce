content_for :title, "Edit Rating"

output_buffer << Ratings::Editor.new("Edit Rating").render_in(self) do |page|
  page.target @rating.rated
  page.rating_form @rating, @spectrum, heading: "Update Your Rating", cancel: rating_path(@rating)
end
