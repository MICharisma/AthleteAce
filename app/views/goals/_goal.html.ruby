output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(goal_card goal do
    html.div(class: "goal-card-header") do
      html.div(class: "goal-card-content") do
        html.div(class: "goal-card-meta") do
          html.h3(class: "goal-card-title") { link_to goal.quest.name, goal.quest, class: "goal-card-title-link" }
          concat goal_status_badge goal, size: :small
        end
        html.p(class: "goal-card-description") { goal.quest.description }
        html.div(class: "goal-detail-content") do
          html.div(class: "goal-progress-stats") do
            html.span { "Progress" }
            html.whitespace
            html.span { "#{goal.progress} / #{goal.quest.highlights.approved.with_approved_achievement.required.count} achievements" }
          end
          concat goal_progress_bar goal, show_percentage: false, size: :small
          html.div(class: "goal-progress-external-text") { "#{goal.percent_complete}% complete" }
        end
      end
      html.div(class: "goal-card-actions") { goal_action_buttons goal, layout: :horizontal }
    end
  end)
end
