output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Correction history"
  html.div(class: "moderation-page people-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · Sports data" }
        html.h1(class: "page-title") { "Correction history" }
        html.p do
          concat pluralize @pagy.count, "recorded edit"
          concat " without a reason" if @pending
        end
      end
    end
    html.div(class: "page-actions") do
      concat link_to "Sports data", admin_catalog_records_path, class: "tool-button"
      concat link_to @pending ? "Show all edits" : "Reasons not supplied", admin_catalog_edits_path(pending: @pending ? nil : "1"), class: "tool-link"
    end
    html.p(class: "round-caption") { "Newest edits first. Each save has its own record. A saved correction may still need to be copied into the seed sources." }
    html.ul(class: "wallet-history") do
      @edits.each do |edit|
        html.li do
          concat link_to "#{edit.record_name} · Edit ##{edit.id}", admin_catalog_edit_path(edit)
          html.p do
            concat edit.actor_name
            html.plain " · "
            concat l edit.created_at, format: :long
            html.plain " · "
            concat edit.after_values.keys.map(&:humanize).join(", ")
          end
          html.p { edit.reason.presence || "Reason not supplied" }
        end
      end
    end
    if @edits.empty?
      html.section(class: "round-panel") do
        html.p { "No matching edits." }
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
