content_for :title, @spectrum.name
concat moderation_notice(@spectrum)
concat render "aces/attribution", ace: @spectrum.created_by

output_buffer << Ratings::SpectrumPage.new(@spectrum).render_in(self) do |page|
  page.heading
  page.notice notice
  page.panel do
    page.description
    page.scale
  end
  page.my_ratings @ratings
  page.back
end
