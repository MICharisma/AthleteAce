content_for :title, @achievement.name
concat moderation_notice(@achievement)

output_buffer << Achievements::Show.new(@achievement, @engagement_summary, earned: @primary_entry).render_in(self) do |page|
  page.back_to_achievements
  page.heading players: @player_count, quests: @highlights.size, earned: @earned_count
  page.training @primary_goal, @player_count if @achievement.practice_scope && @achievement.target
  page.attribution
  page.featured_quests @highlights
end
