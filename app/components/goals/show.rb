# frozen_string_literal: true

class Goals::Show < Goals::Page
  def initialize(goal, entries:, summary:)
    @goal = goal
    @entries = entries
    @summary = summary
  end

  def heading
    page_heading @goal.quest.name, subtitle: t("goals.show.subtitle") do
      link_to t("goals.view_quest"), @goal.quest, class: "goal-action-button goal-action-primary"
      link_to t("goals.show.all"), goals_path, class: "goal-action-button goal-action-secondary"
    end
  end

  def sections(&)
    div(class: "goal-detail-sections", &)
  end

  def status(required)
    div(class: "goal-detail-card") do
      div(class: "goal-detail-header") do
        h2(class: "goal-detail-title") { t("goals.show.status") }
        status_badge @goal, :medium
      end
      div(class: "goal-detail-content") { div { goal_progress @goal, required } }
    end
  end

  def quest_description
    div(class: "goal-detail-card") do
      h2(class: "goal-detail-title") { t("goals.show.description") }
      p(class: "text-gray-700 leading-relaxed") { @goal.quest.description }
    end
  end

  def achievements(highlights, title)
    div(class: "achievements-section") do
      h2(class: "achievements-section-title") { title }
      if highlights.empty?
        p(class: "achievements-empty") { t("goals.show.empty") }
      else
        div(class: "achievements-list") do
          highlights.each do |highlight|
            render Goals::AchievementRow.new(highlight, goal: @goal, earned: @entries[highlight.achievement_id], summary: @summary)
          end
        end
      end
    end
  end

  def abandon_quest
    return if @goal.status == "completed"

    div(class: "goal-page-actions justify-end") { abandon_button @goal }
  end
end
