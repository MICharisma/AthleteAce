output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Content reports"
  html.div(class: "moderation-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Moderate" }
        html.h1(class: "page-title") { "Content reports" }
        html.p(class: "round-intro") { pluralize(@entries.size, "reported item") }
      end
    end
    if @entries.any?
      html.div(class: "moderation-list") do
        @entries.each do |entry|
          display = admin_display_for(entry.subject)
          revision = entry.subject.respond_to?(:moderation_revision) ? entry.subject.moderation_revision : 1
          html.article(class: "moderation-row") do
            html.div do
              html.div(class: "moderation-header-meta") do
                html.span(class: "moderation-type-badge") { display[:type_label] }
                html.whitespace
                html.span(class: "eyebrow") do
                  concat pluralize(entry.open_count, "open report")
                  html.plain " · "
                  concat entry.reasons.join(", ")
                end
              end
              html.h2 { display[:title] }
              if display[:fields].any?
                html.dl(class: "moderation-fields") do
                  display[:fields].each do |key, value|
                    html.dt { key }
                    html.dd { value }
                  end
                end
              end
            end
            html.div(class: "page-actions") do
              concat button_to "Keep live", moderate_content_report_path(subject_type: entry.subject_type, id: entry.subject_id),
                method: :patch,
                class: "tool-button",
                params: { report_action: "keep", revision: revision, last_report_id: entry.latest_report_id, internal_reason: "Reviewed and kept live" }
              concat button_to "Hide", moderate_content_report_path(subject_type: entry.subject_type, id: entry.subject_id),
                method: :patch,
                class: "game-button",
                params: { report_action: "hide", revision: revision, last_report_id: entry.latest_report_id, internal_reason: "Hidden after report review" }
            end
          end
        end
      end
    else
      html.div(class: "round-panel") do
        html.h2 { "No open content reports." }
      end
    end
  end
end
