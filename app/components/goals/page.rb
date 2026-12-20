class Goals::Page < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID

  STATUS_ICONS = { "not_started" => "player-pause", "in_progress" => "player-play", "completed" => "check" }.freeze

  def view_template
    div(class: "goal-container") { yield self }
  end

  def message(notice)
    p(class: "goal-notice goal-notice-notice", id: "notice", role: "status") { notice } if notice.present?
  end

  private

  def page_heading(title, subtitle: nil, &)
    div(class: "goal-page-header") do
      div(class: "goal-page-header-content") do
        h1(class: "goal-page-title") { title }
        p(class: "goal-page-subtitle") { subtitle } if subtitle
      end
      div(class: "goal-page-actions", &)
    end
  end

  def status_badge(goal, size)
    span(class: "goal-status-badge goal-status-#{goal.status.dasherize} goal-status-badge-#{size}") do
      icon STATUS_ICONS.fetch(goal.status), size: 18, class: "goal-status-icon"
      plain t("goals.statuses.#{goal.status}")
    end
  end

  def goal_progress(goal, total, compact: false)
    percent = goal.percent_complete(total_required: total)
    div(class: "goal-progress-stats") do
      span { t("goals.progress") }
      whitespace if compact
      span(class: ("goal-progress-stats-value" unless compact)) do
        t "goals.achievements", progress: goal.progress, total: total
      end
    end
    progress_bar percent, compact: compact
    progress_label percent if compact
  end

  def progress_bar(percent, compact:)
    size = compact ? "small" : "medium"
    div(class: "goal-progress-container") do
      div(class: "goal-progress-track") do
        div(class: "goal-progress-bar goal-progress-bar-#{size}", style: "width: #{percent}%") do
          span(class: "goal-progress-text") { "#{percent}%" } if !compact && percent > 15
        end
      end
      progress_label percent if !compact && percent <= 15
    end
  end

  def progress_label(percent)
    div(class: "goal-progress-external-text") { t("goals.complete", percent: percent) }
  end

  def abandon_button(goal, compact: false)
    label = t("goals.abandon")
    confirm = t(compact ? "goals.confirm" : "goals.confirm_detail")
    link_to goal_path(goal), class: "goal-action-button goal-action-danger", title: label, aria: { label: label },
      id: dom_id(goal, compact ? :abandon_button_for : :abandon_button_detail),
      data: { turbo_method: :delete, turbo_confirm: confirm, turbo_frame: ("my-goals" if compact) } do
      icon "trash", size: 18
      plain label unless compact
    end
  end
end
