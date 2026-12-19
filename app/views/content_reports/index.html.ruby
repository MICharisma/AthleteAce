content_for :title, "Content reports"

output_buffer << Moderation::ContentReports.render_in(self) do |page|
  page.heading @entries.size
  page.queue @entries
end
