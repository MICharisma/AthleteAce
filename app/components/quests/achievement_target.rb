class Quests::AchievementTarget < ApplicationComponent
  register_output_helper :icon_for_resource
  register_output_helper :link_to_name
  register_output_helper :entity_link

  def initialize(achievement, earned:, variant: :quest)
    @achievement = achievement
    @earned = earned
    @variant = variant
  end

  def view_template
    if @variant == :achievement
      if @achievement.target
        entity_link @achievement.target
      else
        span(class: "entity-chip") { "Target unavailable" }
      end
    else
      span(class: "entity-chip") do
        icon_for_resource @achievement.target_type.underscore, size: 16
        whitespace if @variant == :goal
        @achievement.target ? link_to_name(@achievement.target) : plain("Target unavailable")
      end
    end
    if @achievement.target_type == "Team"
      span(class: "quest-roster-level", data: { roster_level: level }) { t("achievements.roster_levels.#{level}") }
    end
  end

  def level
    (@earned ? @earned.roster_level : @achievement.roster_level) || "mastery"
  end
end
