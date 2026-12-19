# frozen_string_literal: true

class Moderation::DecisionPage < Moderation::ReviewPage
  register_value_helper :number_with_delimiter

  def initialize(log)
    @log = log
  end

  def heading
    link_to "Back to queue", moderation_path, class: "tool-link"
    render PageHeading.new("Decision log", eyebrow: "Moderate") do
      p(class: "round-intro") { @log.reviews_only? ? "Recorded review transitions only." : "Recorded moderation events, including submissions and trusted creation." }
    end
  end

  def filters(actors)
    render Moderation::DecisionFilters.new(@log, moderation_log_path) do |filters|
      filters.content_type(&:titleize)
      filters.decisions actors
    end
  end

  def totals
    section(aria: { label: "Decision totals" }, class: "decision-log-totals") do
      total "Recorded events", @log.counts.values.sum
      Moderation::DecisionLog::ACTIONS.each { |action| total action.titleize, @log.counts.fetch(action, 0) }
    end
    p(class: "round-caption") do
      plain "Totals cover all matching events, not just this page. "
      plain @log.reviews_only? ? "Review transitions exclude submissions and trusted creation." : "They include trusted creation and resubmissions."
      plain " These are not counts of unique posts or reviewer performance."
    end
  end

  def export
    div(class: "page-actions") do
      link_to "Export CSV", moderation_log_path(**@log.filters, format: :csv), class: "tool-button", data: { turbo: false }
      p(class: "round-caption") do
        "All matches, up to #{number_with_delimiter Moderation::DecisionLog::EXPORT_LIMIT} events. Narrow the filters for larger logs."
      end
    end
  end

  def decisions(records, pagy)
    if records.empty?
      section(class: "round-panel") do
        h2 { "No decisions match." }
        p { "Choose different dates or filters to see recorded events." }
      end
      return
    end

    render Moderation::HistoryList.new(records, pagy: pagy) do |decision|
      p(class: "eyebrow") do
        plain "#{decision.action.titleize} · #{decision.subject_type} · revision #{decision.revision} · #{transition decision}"
        plain " · audit record" if decision.action == "overturn" && decision.from_status == decision.to_status
      end
      p { decision.snapshot["name"] || decision.snapshot["target_name"] || "#{decision.subject_type} ##{decision.subject_id}" }
      superseded decision.supersedes_decision if decision.supersedes_decision
      p { decision.internal_reason }
      p(class: "round-caption") { byline decision.actor, "System or deleted account", decision.created_at }
    end
  end

  private

  def total(label, count)
    div do
      p(class: "eyebrow") { label }
      whitespace
      strong { count }
      whitespace
    end
  end
end
