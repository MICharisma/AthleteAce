output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @catalog_title || "Contests"
  concat contests_index_page
end
