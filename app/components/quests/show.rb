class Quests::Show < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID

  register_value_helper :ace_signed_in?
  register_value_helper :can_manage?
  register_value_helper :quest_activity
  register_value_helper :draggable_listable_attrs
  register_value_helper :number_with_delimiter
  register_output_helper :curation_bar_for
  register_output_helper :moderation_notice
  register_output_helper :begin_quest_button
  register_value_helper :results_frame_id

  def initialize(quest, goal, engagement_summary)
    @quest = quest
    @goal = goal
    @entries = goal ? goal.goal_achievements.index_by(&:achievement_id) : {}
    @engagement_summary = engagement_summary
  end

  def view_template
    render ResultsFrame.new do
      if view_context.turbo_frame_request?
        p(class: "flash-notice", role: "status") { view_context.notice } if view_context.notice
        p(class: "flash-alert", role: "alert") { view_context.alert } if view_context.alert
      end
      div(class: "quest-detail", id: dom_id(@quest)) { yield }
    end
  end

  def back_to_quests
    link_to "← All quests", quests_path, class: "tool-link"
  end

  def discovery
    section(id: "quest_discovery", class: "play-panel play-section-heading") do
      div do
        h2 { "Quest Discovery" }
        p { "Explore this quest or find another one." }
      end
      link_to "Next Quest", random_quests_path(previous: @quest.id), class: "tool-button",
        data: { turbo_action: "replace", turbo_prefetch: false }
    end
  end

  def heading(count)
    header(class: "browse-header", **draggable_listable_attrs(@quest)) do
      div do
        p(class: "eyebrow entity-kind", data: { entity: "quest" }) do
          icon "script", size: 14
          plain " Quest · #{pluralize(count, "achievement")}"
        end
        h1(class: "page-title") { @quest.name }
        p(class: "round-intro") { @quest.description }
        curation_bar_for @quest, summary: @engagement_summary
      end
      div(class: "quest-header-actions") do
        activity if @quest.approved?
        if ace_signed_in?
          begin_quest_button @quest, class: "quest-cta", form: { data: { turbo_frame: results_frame_id, turbo_action: "replace" } }
        else
          link_to "Sign in to begin", new_ace_session_path, class: "game-button quest-cta"
        end
      end
    end
  end

  def attribution
    render partial("aces/attribution", ace: @quest.created_by)
    link_to "Edit quest", edit_quest_path(@quest), class: "tool-link" if can_manage?(@quest)
  end

  def empty_state
    div(class: "play-panel play-empty") do
      h2 { "No achievements added yet." }
    end
  end

  def achievements(highlights, heading, show_heading: true)
    return if highlights.empty?

    section(class: "quest-achievements", aria: { label: heading }) do
      h2(class: "eyebrow") { heading } if show_heading
      ul { highlights.each { |highlight| achievement_row highlight } }
    end
  end

  private

  def activity
    dl(class: "quest-activity", aria: { label: t(".activity") }) do
      quest_activity(@quest).each do |label, count|
        div do
          dt { t(".#{label}") }
          whitespace
          dd { number_with_delimiter(count) }
        end
      end
    end
  end

  def achievement_row(highlight)
    achievement = highlight.achievement
    earned = @entries[achievement.id]
    player_count = achievement.target_player_count(earned)
    li(class: "quest-achievement", **draggable_listable_attrs(achievement, data: { entity: "achievement" })) do
      div(class: "quest-achievement-copy") do
        moderation_notice highlight
        h3 { link_to achievement.name, achievement_path(achievement) }
        render Quests::AchievementDetails.new(achievement, earned: earned, summary: @engagement_summary)
      end
      div(class: "quest-achievement-side") do
        render Quests::Session.new(achievement, goal: @goal)
        edit_controls highlight if can_manage?(@quest)
        render Quests::RosterProgress.new(earned, required: player_count) if player_count
      end
    end
  end

  def edit_controls(highlight)
    div(class: "page-actions") do
      link_to "Edit", edit_quest_highlight_path(@quest, highlight), class: "tool-link"
      button_to "Remove", quest_highlight_path(@quest, highlight), method: :delete, class: "tool-link", data: { turbo_confirm: "Remove this achievement from the quest?" }
    end
  end
end
