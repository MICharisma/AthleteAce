title = t("achievements.index.title")
content_for :title, title

output_buffer << Achievements::Index.new(@engagement_summary).render_in(self) do |page|
  page.message notice
  page.heading title
  page.catalog @achievements, @highlights_by_achievement
end
