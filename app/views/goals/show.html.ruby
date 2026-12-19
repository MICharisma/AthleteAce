output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Goal: #{@goal.quest.name}"
  concat(goal_detail_page @goal, notice: notice do
    concat goal_status_section @goal
    concat quest_description_section @goal.quest
    concat achievements_section @required_highlights, "Required Achievements", goal: @goal, goal_entries: @goal_entries, engagement_summary: @engagement_summary
    if @optional_highlights.any?
      concat achievements_section @optional_highlights, "Optional Achievements", required: false, goal: @goal, goal_entries: @goal_entries, engagement_summary: @engagement_summary
    end
    concat abandon_quest_section @goal
  end)
end
