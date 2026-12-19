output_buffer << Phlex::HTML.render_in(self) do |html|
  progress = quest_progress(goal)
  html.div(class: "quest-progress") do
    html.div(class: "quest-progress-label") do
      html.span do
        concat goal.status.humanize
        html.plain " · "
        concat progress[:completed]
        html.plain " of "
        concat progress[:required]
        html.plain " required achievements"
      end
      html.strong do
        concat progress[:percent]
        html.plain "%"
      end
    end
    html.progress(value: (progress[:percent]).to_s, max: "100", "aria-label": "#{goal.quest.name} progress") do
      concat progress[:percent]
      html.plain "%"
    end
  end
end
