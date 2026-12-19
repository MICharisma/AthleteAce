content_for :title, "Add Achievement to Quest"

output_buffer << Highlights::Editor.new(@highlight, notice: notice).render_in(self) do |page|
  page.details_for @achievement
  page.for_achievement @achievement, @available_quests
end
