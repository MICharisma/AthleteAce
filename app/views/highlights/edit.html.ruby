title = "Edit #{@highlight.achievement.name} in #{@quest.name}"
content_for :title, title

output_buffer << Highlights::Editor.new(@highlight, title: title).render_in(self) do |page|
  page.for_quest @quest
end
