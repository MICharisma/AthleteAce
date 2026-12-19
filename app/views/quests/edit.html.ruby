content_for :title, "Editing quest"

output_buffer << Quests::Editor.new("Editing quest").render_in(self) do |page|
  page.fields @quest
  page.return_link "Show this quest", @quest
  page.return_link "Back to quests", quests_path
end
