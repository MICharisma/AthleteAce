content_for :title, "Your Ratings"

output_buffer << Ratings::Page.new.render_in(self) do |page|
  page.notice notice
  page.div(class: "flex justify-between items-center mb-6") { page.browse_header "Your Ratings" }
  page.history @ratings
end
