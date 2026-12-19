content_for :title, @quest.name
concat moderation_notice(@quest)
highlights = @highlights || @quest.highlights_visible_to(current_ace)
required, optional = highlights.partition(&:required?)

output_buffer << Quests::Show.new(@quest, quest_goal(@quest), @engagement_summary).render_in(self) do |quest|
  quest.back_to_quests
  quest.discovery if @random_mode
  quest.heading highlights.size
  quest.attribution

  quest.empty_state if highlights.empty?
  quest.achievements required, "Required achievements", show_heading: optional.any?
  quest.achievements optional, "Optional achievements"
end
