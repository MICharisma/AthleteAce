content_for :title, t("goals.index.title")

output_buffer << Goals::Index.render_in(self) do |page|
  page.heading
  page.by_status @goals, @required_counts, notice: notice
end
