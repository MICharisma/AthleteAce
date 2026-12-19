output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Seasons"
  concat seasons_index_page
end
