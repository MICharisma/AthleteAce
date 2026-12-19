output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @achievement.name
  concat moderation_notice(@achievement)
  html.div(class: "achievement-detail", id: (dom_id @achievement).to_s) do
    concat link_to t(".all_achievements"), achievements_path, class: "tool-link"
    html.header(class: "browse-header", **draggable_listable_attrs(@achievement)) do
      html.div do
        html.p(class: "eyebrow entity-kind", "data-entity": "achievement") do
          concat icon "medal", size: 14
          html.plain " Achievement · "
          concat @achievement.target_type.underscore.humanize
        end
        html.h1(class: "page-title") { @achievement.name }
        if @achievement.description.present?
          html.p(class: "round-intro") { @achievement.description }
        end
        html.div(class: "quest-achievement-meta") do
          if @achievement.target
            concat entity_link(@achievement.target)
          else
            html.span(class: "entity-chip") { "Target unavailable" }
          end
          if @achievement.target_type == "Team"
            level = (@primary_entry ? @primary_entry.roster_level : @achievement.roster_level) || "mastery"
            html.span(class: "quest-roster-level", data: { roster_level: level }) { t("achievements.roster_levels.#{level}") }
          end
        end
        concat curation_bar_for @achievement, summary: @engagement_summary
      end
      html.div(class: "achievement-header-actions") do
        html.dl(class: "achievement-stats", "aria-label": (t(".stats")).to_s) do
          if @player_count&.positive?
            html.div do
              html.dt { t(".players") }
              html.dd { number_with_delimiter(@player_count) }
            end
          end
          html.div do
            html.dt { t(".quests") }
            html.dd { number_with_delimiter(@highlights.size) }
          end
          if @achievement.approved?
            html.div do
              html.dt { t(".earned") }
              html.dd { number_with_delimiter(@earned_count) }
            end
          end
        end
        if ace_signed_in? || admin_signed_in?
          html.div(class: "page-actions") do
            concat link_to "Add to quest", new_highlight_path(achievement_id: @achievement.id), class: "tool-button" if ace_signed_in?
            if admin_signed_in?
              concat link_to "Edit", edit_achievement_path(@achievement), class: "tool-button"
              concat button_to "Delete", @achievement, method: :delete, class: "tool-link achievement-delete-link", data: { turbo_confirm: "Delete this achievement?" }
            end
          end
        end
      end
    end
    if @achievement.practice_scope && @achievement.target
      html.section(class: "play-panel achievement-play-panel", "aria-labelledby": "achievement-play-title") do
        html.div(class: "achievement-play-copy") do
          html.h2(id: "achievement-play-title") { t(".train_heading") }
          if @achievement.target_type == "Team"
            level = (@primary_entry ? @primary_entry.roster_level : @achievement.roster_level) || "mastery"
            if level == "mastery"
              html.p { t(".roster_mastery_hint") }
            else
              html.p { t(".roster_level_hint", count: @player_count, level: t("achievements.roster_levels.#{level}")) }
            end
          else
            html.p { t(".general_hint") }
          end
          if @primary_entry && @player_count&.positive?
            known = @primary_entry.roster_progress
            completed = @primary_entry.completed_at.present?
            percent = [ (known.fdiv(@player_count) * 100).round, 100 ].min
            html.div(class: "achievement-progress") do
              html.div(class: "achievement-progress-header") do
                html.span(class: "achievement-progress-status", "data-complete": completed.to_s) do
                  concat icon(completed ? "check" : "target", size: 16)
                  concat completed ? t(".completed") : t(".in_progress")
                end
                html.span(class: "quest-roster-progress",
                  data: { complete: completed.to_s },
                  aria: { label: t("quests.show.progress", known: known, required: @player_count) }) { "#{known}/#{@player_count}" }
              end
              html.div(class: "quest-progress") do
                html.progress(value: percent.to_s, max: "100", "aria-label": "#{@achievement.name} progress") do
                  concat percent
                  html.plain "%"
                end
              end
              html.p(class: "achievement-progress-goal") do
                html.plain "Tracked in "
                concat link_to @primary_goal.quest.name, goal_path(@primary_goal), class: "achievement-inline-link"
              end
            end
          elsif !ace_signed_in?
            html.p(class: "achievement-guest-note") do
              concat link_to "Sign in", new_ace_session_path, class: "achievement-inline-link"
              html.plain " to track progress toward quests featuring this achievement."
            end
          end
        end
        html.div(class: "achievement-play-controls") { render "quests/achievement_session", achievement: @achievement, goal: @primary_goal, variant: "achievement" }
      end
    end
    concat render "aces/attribution", ace: @achievement.created_by
    html.section(class: "achievement-quests", "aria-labelledby": "achievement-quests-title") do
      html.h2(id: "achievement-quests-title", class: "eyebrow") do
        concat t(".featured_in_quests")
        html.plain " · "
        concat @highlights.size
      end
      if @highlights.any?
        html.ul do
          @highlights.each do |highlight|
            quest = highlight.quest
            goal = quest_goal(quest)
            html.li(class: "achievement-quest-row", **draggable_listable_attrs(quest, data: { entity: "quest" })) do
              html.div(class: "achievement-quest-copy") do
                concat moderation_notice(highlight)
                html.h3 { link_to quest.name, quest_path(quest), class: "achievement-quest-link" }
                if quest.description.present?
                  html.p { quest.description }
                end
                html.div(class: "quest-achievement-meta") do
                  html.span(class: "achievement-quest-role", data: { required: highlight.required?.to_s }) { highlight.required? ? t(".required") : t(".optional") }
                end
                concat curation_bar_for quest, summary: @engagement_summary, compact: true
                if goal
                  html.div(class: "achievement-quest-progress") { render "quests/progress", goal: goal }
                end
              end
              html.div(class: "achievement-quest-side") do
                if ace_signed_in? && quest.approved?
                  concat begin_quest_button quest
                else
                  concat link_to "View quest", quest_path(quest), class: "tool-button"
                end
              end
            end
          end
        end
      else
        html.div(class: "play-panel play-empty") do
          html.h3 { t(".no_quests") }
          html.p { "Add this achievement to a quest so players can work toward it as a goal." }
          html.div(class: "page-actions") do
            if ace_signed_in?
              concat link_to "Add to quest", new_highlight_path(achievement_id: @achievement.id), class: "tool-button"
            end
            concat link_to "Browse quests", quests_path, class: "tool-link"
          end
        end
      end
    end
  end
end
