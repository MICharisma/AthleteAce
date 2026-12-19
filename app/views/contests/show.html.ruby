output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, contest_display_name(@contest)
  concat contest_show_page(@contest)
end
