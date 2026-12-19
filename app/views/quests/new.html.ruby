content_for :title, "New quest"

output_buffer << Quests::Editor.new("New quest").render_in(self) do |page|
  page.fields @quest
  page.return_link "Back to quests", quests_path
end
