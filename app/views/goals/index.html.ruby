content_for :title, t("goals.index.title")

output_buffer << Goals::Index.render_in(self) do |page|
  page.message notice
  page.heading
  page.by_status @goals, @required_counts
end
