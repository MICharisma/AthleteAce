# frozen_string_literal: true

class Goals::Index < Goals::Page
  include Phlex::Rails::Helpers::TurboFrameTag

  def heading
    page_heading(t("goals.index.title")) { browse_quests }
  end

  def by_status(goals, required_counts, notice:)
    turbo_frame_tag "my-goals", target: "_top", class: "index-results" do
      message notice
      div(id: "goals", class: "goals-collection") do
        empty_state if goals.empty?
        goals.group_by(&:status).each do |status, group|
          status_group status, group.size do
            group.each { |goal| card goal, required_counts.fetch(goal.quest_id, 0) }
          end
        end
      end
    end
  end

  private

  def browse_quests
    link_to t("goals.index.browse"), quests_path, class: "goal-action-button goal-action-primary"
  end

  def empty_state
    div(class: "goals-empty-state") do
      div(class: "goals-empty-icon") { icon "target", size: 64 }
      h3(class: "goals-empty-title") { t("goals.index.empty") }
      p(class: "goals-empty-description") { t("goals.index.start") }
      browse_quests
    end
  end

  def status_group(status, count, &)
    div(class: "goals-group") do
      h2(class: "goals-group-title") do
        plain t("goals.index.group", status: t("goals.statuses.#{status}"))
        whitespace
        span(class: "goals-group-count") { "(#{count})" }
      end
      div(class: "goals-group-list", &)
    end
  end

  def card(goal, total)
    div(id: dom_id(goal), class: "goal-card") do
      div(class: "goal-card-header") do
        div(class: "goal-card-content") do
          div(class: "goal-card-meta") do
            h3(class: "goal-card-title") { link_to goal.quest.name, goal.quest, class: "goal-card-title-link" }
            status_badge goal, :small
          end
          p(class: "goal-card-description") { goal.quest.description }
          div(class: "goal-detail-content") { goal_progress goal, total, compact: true }
        end
        div(class: "goal-card-actions") { actions goal }
      end
    end
  end

  def actions(goal)
    div(class: "goal-actions goal-actions-horizontal") do
      link_to t("goals.view_quest"), goal.quest, class: "goal-action-button goal-action-secondary"
      link_to t("goals.index.view"), goal, class: "goal-action-button goal-action-primary"
      abandon_button goal, compact: true unless goal.status == "completed"
    end
  end
end
