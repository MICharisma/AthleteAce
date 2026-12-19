content_for :title, "Add Achievement to #{@quest.name}"

output_buffer << Highlights::Editor.new(@highlight, notice: notice).render_in(self) do |page|
  page.details_for @quest
  page.for_quest @quest, achievements: @available_achievements
end
