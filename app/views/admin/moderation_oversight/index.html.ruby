content_for :title, "Moderation oversight"

output_buffer << Admin::OversightPage.new(@oversight).render_in(self) do |page|
  page.heading
  page.filters
  page.metrics
  page.daily_volume
  page.transitions_by_type
  page.definitions
end
