content_for :title, "Play"
turbo_exempts_page_from_cache if current_ace

output_buffer << Play::Dashboard.render_in(self) do |play|
  if current_ace
    play.render Play::Stadium.new(current_ace)
    play.scoreboard @week, @progress
    play.unfinished_rounds @unfinished_rounds if @unfinished_rounds.present?
    play.study_list @study_targets if @study_targets.present?
    play.render Play::PracticeQueue.new(misses: @misses, due: @due_count, players: @players_today)
    play.groups @group_overviews if @group_overviews.present?
  else
    play.welcome
    play.grid do
      play.preview
      play.guest_progress
    end
  end

  play.game_menu
  play.grid do
    play.quests @active_goals
    play.recent_rounds @recent_rounds if @recent_rounds.present? || !current_ace
  end
end
