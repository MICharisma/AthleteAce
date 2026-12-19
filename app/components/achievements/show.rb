class Achievements::Show < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID

  register_value_helper :ace_signed_in?
  register_value_helper :admin_signed_in?
  register_value_helper :draggable_listable_attrs
  register_value_helper :quest_goal
  register_value_helper :number_with_delimiter
  register_output_helper :curation_bar_for
  register_output_helper :moderation_notice
  register_output_helper :begin_quest_button

  def initialize(achievement, engagement_summary, earned:)
    @achievement = achievement
    @engagement_summary = engagement_summary
    @earned = earned
    @target = Quests::AchievementTarget.new(achievement, earned: earned, variant: :achievement)
  end

  def view_template
    div(class: "achievement-detail", id: dom_id(@achievement)) { yield }
  end

  def back_to_achievements
    link_to t(".all_achievements"), achievements_path, class: "tool-link"
  end

  def heading(players:, quests:, earned:)
    header(class: "browse-header", **draggable_listable_attrs(@achievement)) do
      div do
        p(class: "eyebrow entity-kind", data: { entity: "achievement" }) do
          icon "medal", size: 14
          plain " Achievement · #{@achievement.target_type.underscore.humanize}"
        end
        h1(class: "page-title") { @achievement.name }
        p(class: "round-intro") { @achievement.description } if @achievement.description.present?
        div(class: "quest-achievement-meta") { render @target }
        curation_bar_for @achievement, summary: @engagement_summary
      end
      div(class: "achievement-header-actions") do
        dl(class: "achievement-stats", aria: { label: t(".stats") }) do
          stat t(".players"), players if players&.positive?
          stat t(".quests"), quests
          stat t(".earned"), earned if @achievement.approved?
        end
        actions if ace_signed_in? || admin_signed_in?
      end
    end
  end

  def training(goal, player_count)
    section(class: "play-panel achievement-play-panel", aria: { labelledby: "achievement-play-title" }) do
      div(class: "achievement-play-copy") do
        h2(id: "achievement-play-title") { t(".train_heading") }
        training_hint player_count
        if @earned && player_count&.positive?
          goal_progress goal, player_count
        elsif !ace_signed_in?
          p(class: "achievement-guest-note") do
            link_to "Sign in", new_ace_session_path, class: "achievement-inline-link"
            plain " to track progress toward quests featuring this achievement."
          end
        end
      end
      div(class: "achievement-play-controls") do
        render Quests::Session.new(@achievement, goal: goal, variant: :achievement)
      end
    end
  end

  def attribution
    render partial("aces/attribution", ace: @achievement.created_by)
  end

  def featured_quests(highlights)
    section(class: "achievement-quests", aria: { labelledby: "achievement-quests-title" }) do
      h2(id: "achievement-quests-title", class: "eyebrow") { "#{t(".featured_in_quests")} · #{highlights.size}" }
      if highlights.any?
        ul { highlights.each { |highlight| quest_row highlight } }
      else
        empty_state
      end
    end
  end

  private

  def stat(label, value)
    div do
      dt { label }
      dd { number_with_delimiter(value) }
    end
  end

  def actions
    div(class: "page-actions") do
      link_to "Add to quest", new_highlight_path(achievement_id: @achievement.id), class: "tool-button" if ace_signed_in?
      if admin_signed_in?
        link_to "Edit", edit_achievement_path(@achievement), class: "tool-button"
        button_to "Delete", @achievement, method: :delete, class: "tool-link achievement-delete-link", data: { turbo_confirm: "Delete this achievement?" }
      end
    end
  end

  def training_hint(player_count)
    if @achievement.target_type == "Team"
      level = @target.level
      if level == "mastery"
        p { t(".roster_mastery_hint") }
      else
        p { t(".roster_level_hint", count: player_count, level: t("achievements.roster_levels.#{level}")) }
      end
    else
      p { t(".general_hint") }
    end
  end

  def goal_progress(goal, player_count)
    completed = @earned.completed_at.present?
    percent = [ (@earned.roster_progress.fdiv(player_count) * 100).round, 100 ].min
    div(class: "achievement-progress") do
      div(class: "achievement-progress-header") do
        span(class: "achievement-progress-status", data: { complete: completed.to_s }) do
          icon completed ? "check" : "target", size: 16
          plain completed ? t(".completed") : t(".in_progress")
        end
        render Quests::RosterProgress.new(@earned, required: player_count)
      end
      div(class: "quest-progress") do
        progress(value: percent.to_s, max: "100", aria: { label: "#{@achievement.name} progress" }) { "#{percent}%" }
      end
      p(class: "achievement-progress-goal") do
        plain "Tracked in "
        link_to goal.quest.name, goal_path(goal), class: "achievement-inline-link"
      end
    end
  end

  def quest_row(highlight)
    quest = highlight.quest
    goal = quest_goal(quest)
    li(class: "achievement-quest-row", **draggable_listable_attrs(quest, data: { entity: "quest" })) do
      div(class: "achievement-quest-copy") do
        moderation_notice(highlight)
        h3 { link_to quest.name, quest_path(quest), class: "achievement-quest-link" }
        if quest.description.present?
          p { quest.description }
        end
        div(class: "quest-achievement-meta") do
          span(class: "achievement-quest-role", data: { required: highlight.required?.to_s }) { highlight.required? ? t(".required") : t(".optional") }
        end
        curation_bar_for quest, summary: @engagement_summary, compact: true
        if goal
          div(class: "achievement-quest-progress") { render partial("quests/progress", goal: goal) }
        end
      end
      div(class: "achievement-quest-side") do
        if ace_signed_in? && quest.approved?
          begin_quest_button quest
        else
          link_to "View quest", quest_path(quest), class: "tool-button"
        end
      end
    end
  end

  def empty_state
    div(class: "play-panel play-empty") do
      h3 { t(".no_quests") }
      p { "Add this achievement to a quest so players can work toward it as a goal." }
      div(class: "page-actions") do
        if ace_signed_in?
          link_to "Add to quest", new_highlight_path(achievement_id: @achievement.id), class: "tool-button"
        end
        link_to "Browse quests", quests_path, class: "tool-link"
      end
    end
  end
end
