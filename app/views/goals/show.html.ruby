content_for :title, t("goals.show.title", name: @goal.quest.name)

output_buffer << Goals::Show.new(@goal, entries: @goal_entries, summary: @engagement_summary).render_in(self) do |page|
  page.message notice
  page.heading
  page.sections do
    page.status @required_highlights.size
    page.quest_description
    page.achievements @required_highlights, t("goals.show.required")
    page.achievements @optional_highlights, t("goals.show.optional") if @optional_highlights.any?
    page.abandon_quest
  end
end
