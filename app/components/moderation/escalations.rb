# frozen_string_literal: true

class Moderation::Escalations < Moderation::ReviewPage
  def heading(open_count)
    render PageHeading.new("Escalations", eyebrow: "Moderate") do
      p(class: "round-intro") { "#{pluralize open_count, 'open case'} · Admin resolution required" }
    end
  end

  def tabs(current)
    nav(class: "history-tabs", aria: { label: "Escalation status" }) do
      %w[open resolved].each do |status|
        link_to status.titleize, escalations_path(status: status), aria: { current: current == status ? "page" : nil }
      end
    end
  end

  def empty(status)
    section(class: "round-panel") do
      h2 { "No #{status} escalations." }
      p { "Cases escalated from submissions and ace profiles appear here." }
    end
  end

  def cases(records, pagy)
    render Moderation::HistoryList.new(records, pagy: pagy) do |escalation|
      p(class: "eyebrow") { "#{escalation.subject_type} · #{escalation.resolved_at? ? 'Resolved' : 'Open'}" }
      h2 { link_to escalation.subject_label, escalation_path(escalation) }
      p { escalation.reason }
      p(class: "round-caption") do
        plain "Escalated #{l escalation.created_at, format: :long} · "
        escalation.requested_by ? ace_identity(escalation.requested_by) : plain("Deleted reviewer")
      end
    end
  end
end
