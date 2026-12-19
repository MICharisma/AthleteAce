class Goals::AchievementRow < ApplicationComponent
  register_value_helper :draggable_listable_attrs

  def initialize(highlight, goal:, earned:, summary:)
    @achievement = highlight.achievement
    @required = highlight.required?
    @goal = goal
    @earned = earned
    @summary = summary
  end

  def view_template
    data = { complete: @earned&.completed_at.present?.to_s, entity: "achievement" }
    div(class: "achievement-item", **draggable_listable_attrs(@achievement, data: data)) do
      div(class: "goal-achievement-main") do
        status_icon
        div(class: "achievement-content") do
          h3(class: "achievement-name") { link_to @achievement.name, achievement_path(@achievement), class: "achievement-name-link" }
          render Quests::AchievementDetails.new(@achievement, earned: @earned, summary: @summary, variant: :goal)
        end
      end
      practice @achievement.target_player_count(@earned)
    end
  end

  private

  def status_icon
    div(class: "achievement-icon-container") do
      if @earned&.completed_at
        icon "check", class: "achievement-icon-completed"
      else
        icon "star", class: @required ? "achievement-icon-required" : "achievement-icon-optional"
      end
    end
  end

  def practice(player_count)
    return unless player_count

    div(class: "goal-achievement-side") do
      render Quests::Session.new(@achievement, goal: @goal, variant: :goal)
      render Quests::RosterProgress.new(@earned, required: player_count)
    end
  end
end
