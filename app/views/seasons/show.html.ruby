output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, season_full_name(@season)
  concat season_show_page(@season)
end
