content_for :title, "Play"

output_buffer << Play::Dashboard.render_in(self) do |play|
  play.welcome
  play.scoreboard @week, @progress if current_ace

  play.grid has_round: @unfinished_rounds.present? do
    play.quick_round
    play.unfinished_rounds @unfinished_rounds
  end

  play.study_list @study_targets if @study_targets.present?
  play.render Play::PracticeQueue.new(misses: @misses, due: @due_count, players: @players_today) if current_ace
  play.groups @group_overviews if @group_overviews.present?
  play.game_menu

  play.grid do
    play.quests @active_goals
    play.recent_rounds @recent_rounds
  end
end
