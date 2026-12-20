output_buffer << Phlex::HTML.render_in(self) do |html|
  html.article(id: dom_id(quest), class: "quest-card", **draggable_listable_attrs(quest, data: { entity: "quest" })) do
    html.div(class: "quest-card-top") do
      concat icon "script", size: 28
      concat quest_achievements_indicator quest
    end
    concat moderation_notice quest
    html.h2 { quest_card_title_link(quest) }
    html.p(class: "flash-notice", role: "status") { message } if local_assigns[:message]
    html.p(class: "quest-card-description") { quest.description }
    if (participants = quest_participants_badge quest)
      html.div(class: "quest-card-meta") { participants }
    end
    if (goal = quest_goal quest)
      html.render Quests::Progress.new(goal)
    end
    concat curation_bar_for quest, summary: @engagement_summary
    concat quest_card_actions quest
  end
end
