content_for :title, "Escalations"

output_buffer << Moderation::Escalations.new.render_in(self) do |page|
  page.heading @open_count
  page.tabs @status
  page.empty @status if @escalations.empty?
  page.cases @escalations, @pagy
end
