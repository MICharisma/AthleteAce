content_for :title, t("shared_space.title")

output_buffer << SharedSpaces::Timeline.new(@shared_space, @manage_places_url).render_in(self) do |page|
  page.heading
  if @state == :ready
    page.totals
    page.jump_nav
    page.homes @engagement_summary
    page.trips @engagement_summary
  else
    page.empty_state @state
  end
end
