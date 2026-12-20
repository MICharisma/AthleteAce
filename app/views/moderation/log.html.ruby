content_for :title, "Moderation decisions"

output_buffer << Moderation::DecisionPage.new(@log).render_in(self) do |page|
  page.heading
  page.render ResultsFrame.new do
    page.filters @actors
    page.totals
    page.export
    page.decisions @decisions, @pagy
  end
end
