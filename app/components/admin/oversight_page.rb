# frozen_string_literal: true

class Admin::OversightPage < ApplicationComponent
  register_value_helper :distance_of_time_in_words
  register_value_helper :number_with_delimiter
  register_value_helper :number_to_percentage

  ACTIONS = %w[approve reject hide reopen overturn].freeze

  def initialize(oversight)
    @oversight = oversight
    @log = oversight.log
  end

  def view_template
    div(class: "moderation-oversight people-page") { yield }
  end

  def heading
    header(class: "browse-header") do
      div do
        p(class: "eyebrow") { "Admin" }
        h1(class: "page-title") { "Moderation oversight" }
        p(class: "round-caption") { "As of #{@log.as_of.strftime('%B %-d, %Y · %H:%M:%S UTC')}" }
      end
      div(class: "page-actions") do
        link_to "Overview", admin_path, class: "tool-button"
        link_to "Decision log", moderation_log_path(**@log.filters), class: "tool-button"
        link_to "Escalations", escalations_path, class: "tool-button"
      end
    end
  end

  def filters
    render Moderation::DecisionFilters.new(@log, admin_moderation_oversight_path) do |filters|
      filters.content_type(&:pluralize)
    end
    p(class: "round-caption") { "Up to #{Admin::ModerationOversight::MAX_DAYS} inclusive UTC days. The current day is incomplete." }
  end

  def metrics
    section(class: "oversight-metrics", aria: { label: "Review metrics" }) do
      metric "total", "Review events", number_with_delimiter(@oversight.counts.values.sum) do
        plain "Across the selected dates."
      end
      pending_wait @oversight.pending_wait
      changes = @oversight.counts.fetch("hide", 0) + @oversight.counts.fetch("reopen", 0)
      metric("changes", "Later status changes", changes) { plain "Hides and reopenings." }
      overturn_rate @oversight.overturn_rate
    end
    p(class: "round-caption") { "Counts include approvals, rejections, hides, reopenings and formal overturns. These are recorded events, not unique submissions, reviewer rankings or review targets. Submissions, trusted creation and content-edit events are excluded." }
    if @oversight.counts.empty?
      section(class: "round-panel") do
        h2(class: "profile-section-title") { "No recorded review events" }
        p { "Choose different dates or a broader content type." }
      end
    end
  end

  def daily_volume
    section(class: "round-panel", aria: { labelledby: "oversight-volume-title" }) do
      h2(id: "oversight-volume-title", class: "profile-section-title") { "Review events by day" }
      daily_chart
      daily_values
    end
  end

  def transitions_by_type
    types = @log.type ? [ @log.type ] : Moderation::Policy::QUEUE_TYPES.keys
    section(class: "round-panel", aria: { labelledby: "oversight-type-title" }) do
      h2(id: "oversight-type-title", class: "profile-section-title") { "Recorded transitions by content type" }
      p(class: "round-caption") { "Open a count to inspect its matching decision records." }
      render Admin::DataTable.new("Type", *ACTIONS.map(&:titleize), scope: "col") do
        types.each do |type|
          tr do
            th(scope: "row") { type.pluralize }
            ACTIONS.each { |action| td { event_link type, action } }
          end
        end
      end
    end
  end

  def definitions
    section(class: "round-panel", "aria-labelledby": "oversight-definitions-title") do
      h2(id: "oversight-definitions-title", class: "profile-section-title") { "What these metrics mean" }
      p { "Pending wait runs from a recorded submission or reopening to the next approval or rejection of that same content revision. The decision must fall within the selected dates; its pending entry can be earlier. Missing or inconsistent pairs are excluded from the median and remain in the event counts. The wait measures elapsed calendar time, including handoffs." }
      p { "Formal overturn rate tracks approvals, rejections, and hides from these dates that an admin formally overturned via linked decision records as of the report timestamp, including audit-only overturns on refunded shout-outs. Ordinary hides and reopenings without formal linkage describe publication-state changes separately and do not count as overturns." }
    end
  end

  private

  def metric(key, label, value)
    div(class: "round-panel") do
      p(class: "eyebrow") { label }
      strong(data: { oversight: key }) { value }
      p(class: "round-caption") { yield }
    end
  end

  def pending_wait(wait)
    duration = wait[:median_seconds] ? distance_of_time_in_words(0, wait[:median_seconds], include_seconds: true) : "Not recorded"
    metric "wait", "Median pending wait", duration do
      plain "#{wait[:matched]} of #{wait[:total]} decision pairs matched."
    end
  end

  def overturn_rate(overturns)
    rate = overturns[:rate] ? number_to_percentage(overturns[:rate] * 100, precision: 1) : "Not recorded"
    metric "overturn-rate", "Overturn rate", rate do
      plain "#{overturns[:overturned]} of #{overturns[:reviewed]} decisions overturned."
      if overturns[:recorded_in_range].positive?
        whitespace
        link_to pluralize(overturns[:recorded_in_range], "overturn"), log_path(decision_action: "overturn"), class: "tool-link"
        plain " recorded in range."
      end
    end
  end

  def daily_chart
    maximum = [ @oversight.daily.values.max, 1 ].max
    ol(class: "oversight-chart", aria: { label: "Daily review events" }) do
      @oversight.daily.each do |date, count|
        label = "#{date}: #{pluralize count, 'event'}"
        li(title: label) do
          span(aria: { hidden: "true" }, style: "height: #{count.fdiv(maximum) * 100}%")
          span(class: "sr-only") { label }
        end
      end
    end
    div(class: "oversight-axis") do
      time { @log.from.iso8601 }
      span { "Peak #{pluralize @oversight.daily.values.max, 'event'} per day" }
      time { @log.through.iso8601 }
    end
  end

  def daily_values
    details(class: "oversight-daily-values") do
      summary { "Daily values" }
      ul do
        @oversight.daily.each do |date, count|
          li do
            link_to date.iso8601, log_path(from: date.iso8601, through: date.iso8601), class: "tool-link"
            whitespace
            span { pluralize count, "event" }
          end
        end
      end
    end
  end

  def event_link(type, action)
    count = @oversight.by_type.fetch([ type, action ], 0)
    link_to count, log_path(item_type: type, decision_action: action), class: "tool-link",
      aria: { label: "#{type.pluralize} #{action}: #{count} events" }
  end

  def log_path(**filters)
    moderation_log_path(**@log.filters.merge(filters))
  end
end
