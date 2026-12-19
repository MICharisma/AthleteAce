output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @quest.name
  concat moderation_notice(@quest)
  goal = quest_goal(@quest)
  goal_entries = goal ? goal.goal_achievements.index_by(&:achievement_id) : {}
  highlights = @highlights || @quest.highlights.visible_to(current_ace).where(achievement: Achievement.visible_to(current_ace)).ordered.includes(achievement: :target).to_a
  required, optional = highlights.partition(&:required?)
  html.div(class: "quest-detail", id: (dom_id @quest).to_s) do
    concat link_to "← All quests", quests_path, class: "tool-link"
    if @random_mode
      html.section(id: "quest_discovery", class: "play-panel play-section-heading") do
        html.div do
          html.h2 { "Quest Discovery" }
          html.p { "Explore this quest or find another one." }
        end
        concat link_to "Next Quest", random_quests_path, class: "tool-button"
      end
    end
    html.header(class: "browse-header", **draggable_listable_attrs(@quest)) do
      html.div do
        html.p(class: "eyebrow entity-kind", "data-entity": "quest") do
          concat icon "script", size: 14
          html.plain " Quest · "
          concat pluralize(highlights.size, "achievement")
        end
        html.h1(class: "page-title") { @quest.name }
        html.p(class: "round-intro") { @quest.description }
        concat curation_bar_for @quest, summary: @engagement_summary
      end
      html.div(class: "quest-header-actions") do
        if @quest.approved?
          html.dl(class: "quest-activity", aria: { label: t(".activity") }) do
            quest_activity(@quest).each do |label, count|
              html.div do
                html.dt { t(".#{label}") }
                html.whitespace
                html.dd { number_with_delimiter(count) }
              end
            end
          end
        end
        if ace_signed_in?
          concat begin_quest_button @quest, class: "quest-cta"
        else
          concat link_to "Sign in to begin", new_ace_session_path, class: "game-button quest-cta"
        end
      end
    end
    concat render "aces/attribution", ace: @quest.created_by
    concat link_to "Edit quest", edit_quest_path(@quest), class: "tool-link" if can_manage?(@quest)
    if highlights.empty?
      html.div(class: "play-panel play-empty") do
        html.h2 { "No achievements added yet." }
      end
    end
    [[required, "Required achievements"], [optional, "Optional achievements"]].each do |entries, heading|
      next if entries.empty?
      html.section(class: "quest-achievements", aria: { label: heading }) do
        html.h2(class: "eyebrow") { heading } if optional.any?
        html.ul do
          entries.each do |highlight|
            achievement = highlight.achievement
            earned = goal_entries[achievement.id]
            player_count = earned&.target_player_count || achievement.fixed_roster_requirement || achievement.roster_snapshot&.fetch(:ids)&.size
            html.li(class: "quest-achievement", **draggable_listable_attrs(achievement, data: { entity: "achievement" })) do
              html.div(class: "quest-achievement-copy") do
                concat moderation_notice(highlight)
                html.h3 { link_to(achievement.name, achievement_path(achievement)) }
                html.p { achievement.description } if achievement.description.present?
                html.div(class: "quest-achievement-meta") do
                  html.span(class: "entity-chip") do
                    concat icon_for_resource achievement.target_type.underscore, size: 16
                    concat achievement.target ? link_to_name(achievement.target) : "Target unavailable"
                  end
                  if achievement.target_type == "Team"
                    level = (earned ? earned.roster_level : achievement.roster_level) || "mastery"
                    html.span(class: "quest-roster-level", data: { roster_level: level }) { t("achievements.roster_levels.#{level}") }
                  end
                end
                concat curation_bar_for achievement, summary: @engagement_summary, compact: true
              end
              html.div(class: "quest-achievement-side") do
                concat render "quests/achievement_session", achievement: achievement, goal: goal
                if can_manage?(@quest)
                  html.div(class: "page-actions") do
                    concat link_to "Edit", edit_quest_highlight_path(@quest, highlight), class: "tool-link"
                    concat button_to "Remove", quest_highlight_path(@quest, highlight), method: :delete, class: "tool-link", data: { turbo_confirm: "Remove this achievement from the quest?" }
                  end
                end
                if player_count
                  known = earned&.roster_progress || 0
                  html.span(class: "quest-roster-progress",
                    data: { complete: earned&.completed_at.present?.to_s },
                    aria: { label: t(".progress", known: known, required: player_count) }) { "#{known}/#{player_count}" }
                end
              end
            end
          end
        end
      end
    end
  end
end
