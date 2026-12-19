content_for :title, "New achievement"

output_buffer << Quests::Editor.new("New achievement").render_in(self) do |page|
  page.fields @achievement do |form|
    page.render Achievements::TargetFields.new(form, @achievement, quest_id: params[:quest_id])
  end
  page.return_link "Back to achievements", achievements_path
end
