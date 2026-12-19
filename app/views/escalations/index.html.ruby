output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Escalations"
  html.div(class: "moderation-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Moderate" }
        html.h1(class: "page-title") { "Escalations" }
        html.p(class: "round-intro") do
          concat pluralize @open_count, "open case"
          html.plain " · Admin resolution required"
        end
      end
    end
    html.nav(class: "history-tabs", "aria-label": "Escalation status") do
      %w[open resolved].each do |status|
        concat link_to status.titleize, escalations_path(status: status), aria: { current: @status == status ? "page" : nil }
      end
    end
    if @escalations.empty?
      html.section(class: "round-panel") do
        html.h2 do
          html.plain "No "
          concat @status
          html.plain " escalations."
        end
        html.p { "Cases escalated from submissions and ace profiles appear here." }
      end
    end
    html.ol(class: "moderation-list") do
      @escalations.each do |escalation|
        html.li(class: "moderation-row") do
          html.div do
            html.p(class: "eyebrow") do
              concat escalation.subject_type
              html.plain " · "
              concat escalation.resolved_at? ? "Resolved" : "Open"
            end
            html.h2 { link_to escalation.subject_label, escalation_path(escalation) }
            html.p { escalation.reason }
            html.p(class: "round-caption") do
              html.plain "Escalated "
              concat l escalation.created_at, format: :long
              html.plain " · "
              concat escalation.requested_by ? ace_identity(escalation.requested_by) : "Deleted reviewer"
            end
          end
        end
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
