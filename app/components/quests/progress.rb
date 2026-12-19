# frozen_string_literal: true

class Quests::Progress < ApplicationComponent
  register_value_helper :quest_progress

  def initialize(goal)
    @goal = goal
  end

  def view_template
    totals = quest_progress @goal
    div(class: "quest-progress") do
      div(class: "quest-progress-label") do
        span { "#{@goal.status.humanize} · #{totals[:completed]} of #{totals[:required]} required achievements" }
        strong { "#{totals[:percent]}%" }
      end
      progress(value: totals[:percent], max: 100, aria: { label: "#{@goal.quest.name} progress" }) { "#{totals[:percent]}%" }
    end
  end
end
