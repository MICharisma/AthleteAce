output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Contests"
  concat contests_index_page
end
