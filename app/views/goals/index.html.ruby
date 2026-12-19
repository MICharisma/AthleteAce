output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "My Goals"
  concat(goals_index_page "My Goals", notice: notice do
    concat goals_collection_with_grouping @goals
  end)
end
