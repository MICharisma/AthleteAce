class Quests::AchievementDetails < ApplicationComponent
  register_output_helper :curation_bar_for

  def initialize(achievement, earned:, summary:, variant: :quest)
    @achievement = achievement
    @earned = earned
    @summary = summary
    @variant = variant
  end

  def view_template
    if @achievement.description.present?
      p(class: ("achievement-description" if @variant == :goal)) { @achievement.description }
    end
    div(class: "quest-achievement-meta") do
      render Quests::AchievementTarget.new(@achievement, earned: @earned, variant: @variant)
    end
    curation_bar_for @achievement, summary: @summary, compact: true
  end
end
