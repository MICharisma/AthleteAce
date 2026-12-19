content_for :title, "Rating Details"

output_buffer << Ratings::Details.new(@rating).render_in(self) do |page|
  page.notice notice
  page.browse_header "Rating Details"
  page.panel do
    page.target
    page.spectrum
    page.score
    page.notes
    page.rating_date
    page.actions
  end
end
