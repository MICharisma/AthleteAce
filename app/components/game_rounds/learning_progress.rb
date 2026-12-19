# frozen_string_literal: true

class GameRounds::LearningProgress < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID
  register_value_helper :quest_practice_path

  def initialize(entry, recorded:)
    @entry = entry
    @goal = entry.goal
    @recorded = recorded
  end

  def view_template
    title_id = dom_id(@entry, :round_quest_progress_title)
    section(class: "round-panel round-learning-progress", aria: { labelledby: title_id }) do
      h2(id: title_id, class: "profile-section-title") { @goal.status == "completed" ? "Quest complete" : "Your quest progress" }
      link_to @goal.quest.name, quest_path(@goal.quest), class: "play-quest-name"
      recorded_progress if @recorded && @recorded["after"]
      render Quests::Progress.new(@goal)
      achievement_progress
      next_step
    end
  end

  private

  def recorded_progress
    dl(class: "round-stats round-recorded-quest-progress", aria: { label: "Recorded quest progress" }) do
      recorded_point "before", "At round start"
      recorded_point "after", "At round finish"
    end
  end

  def recorded_point(key, label)
    point = @recorded.fetch(key)
    div do
      dt { label }
      dd(data: { quest_progress_point: key }) do
        "#{point.fetch('percent')}% · #{point.fetch('completed')} of #{point.fetch('required')} required achievements"
      end
    end
  end

  def achievement_progress
    h3 { @entry.achievement.name }
    p { "#{@entry.roster_progress} of #{@entry.target_player_count} players answered correctly since adoption." }
    p(class: "round-caption") { "Current progress for your adopted roster. Your saved round score stays recorded above." }
    p(class: "round-caption") { "Achievement complete." } if @entry.completed_at
  end

  def next_step
    if @goal.status == "completed"
      link_to "Explore quests", quests_path, class: "game-button"
      return
    end

    achievement = @entry.completed_at ? @goal.next_achievement : @entry.achievement
    path = quest_practice_path(achievement, goal: @goal, remaining: true) if achievement
    if path
      label = achievement.id == @entry.achievement_id ? "Continue achievement: #{achievement.name}" : "Next achievement: #{achievement.name}"
      link_to label, path, class: "game-button"
    else
      link_to "View quest", quest_path(@goal.quest), class: "game-button"
    end
  end
end
