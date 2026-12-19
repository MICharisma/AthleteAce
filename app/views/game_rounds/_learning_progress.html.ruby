output_buffer << Phlex::HTML.render_in(self) do |html|
  goal = entry.goal
  title_id = dom_id(entry, :round_quest_progress_title)
  html.section(class: "round-panel round-learning-progress", "aria-labelledby": title_id.to_s) do
    html.h2(id: title_id.to_s, class: "profile-section-title") { goal.status == "completed" ? "Quest complete" : "Your quest progress" }
    concat link_to goal.quest.name, quest_path(goal.quest), class: "play-quest-name"
    recorded = @round.scope["quest_progress"]&.find { |snapshot| snapshot["goal_id"] == goal.id }
    if recorded && recorded["after"]
      html.dl(class: "round-stats round-recorded-quest-progress", "aria-label": "Recorded quest progress") do
        { "before" => "At round start", "after" => "At round finish" }.each do |key, label|
          progress = recorded.fetch(key)
          html.div do
            html.dt { label }
            html.dd("data-quest-progress-point": key.to_s) do
              concat progress.fetch("percent")
              html.plain "% · "
              concat progress.fetch("completed")
              html.plain " of "
              concat progress.fetch("required")
              html.plain " required achievements"
            end
          end
        end
      end
    end
    concat render "quests/progress", goal: goal
    html.h3 { entry.achievement.name }
    html.p do
      concat entry.roster_progress
      html.plain " of "
      concat entry.target_player_count
      html.plain " players answered correctly since adoption."
    end
    html.p(class: "round-caption") { "Current progress for your adopted roster. Your saved round score stays recorded above." }
    if entry.completed_at
      html.p(class: "round-caption") { "Achievement complete." }
    end
    if goal.status == "completed"
      concat link_to "Explore quests", quests_path, class: "game-button"
    else
      achievement = entry.completed_at ? goal.next_achievement : entry.achievement
      path = quest_practice_path(achievement, goal: goal, remaining: true) if achievement
      if path
        label = achievement.id == entry.achievement_id ? "Continue achievement: #{achievement.name}" : "Next achievement: #{achievement.name}"
        concat link_to label, path, class: "game-button"
      else
        concat link_to "View quest", quest_path(goal.quest), class: "game-button"
      end
    end
  end
end
