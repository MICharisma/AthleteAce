output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Moderation oversight"
  log = @oversight.log
  wait = @oversight.pending_wait
  overturns = @oversight.overturn_rate
  types = log.type ? [log.type] : Moderation::Policy::QUEUE_TYPES.keys
  html.div(class: "moderation-oversight people-page") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin" }
        html.h1(class: "page-title") { "Moderation oversight" }
        html.p(class: "round-caption") do
          html.plain "As of "
          concat log.as_of.strftime("%B %-d, %Y · %H:%M:%S UTC")
        end
      end
      html.div(class: "page-actions") do
        concat link_to "Overview", admin_path, class: "tool-button"
        concat link_to "Decision log", moderation_log_path(**log.filters), class: "tool-button"
        concat link_to "Escalations", escalations_path, class: "tool-button"
      end
    end
    concat(form_with url: admin_moderation_oversight_path, method: :get, class: "decision-log-filters" do |form|
      html.div do
        concat form.label :from, "From (UTC)"
        concat form.date_field :from, value: log.from.iso8601, required: true, max: log.as_of.to_date.iso8601, class: "account-input"
      end
      html.div do
        concat form.label :through, "Through (UTC)"
        concat form.date_field :through, value: log.through.iso8601, required: true, max: log.as_of.to_date.iso8601, class: "account-input"
      end
      html.div do
        concat form.label :item_type, "Content type"
        concat form.select :item_type, options_for_select(Moderation::Policy::QUEUE_TYPES.keys.map { |type| [type.pluralize, type] }, log.type), { include_blank: "All types" }, class: "account-input"
      end
      html.div(class: "page-actions") do
        concat form.submit "Apply filters", class: "tool-button"
        concat link_to "Clear filters", admin_moderation_oversight_path, class: "tool-link"
      end
    end)
    html.p(class: "round-caption") do
      html.plain "Up to "
      concat Admin::ModerationOversight::MAX_DAYS
      html.plain " inclusive UTC days. The current day is incomplete."
    end
    html.section(class: "oversight-metrics", "aria-label": "Review metrics") do
      html.div(class: "round-panel") do
        html.p(class: "eyebrow") { "Review events" }
        html.strong("data-oversight": "total") { number_with_delimiter @oversight.counts.values.sum }
        html.p(class: "round-caption") { "Across the selected dates." }
      end
      html.div(class: "round-panel") do
        html.p(class: "eyebrow") { "Median pending wait" }
        html.strong("data-oversight": "wait") { wait[:median_seconds] ? distance_of_time_in_words(0, wait[:median_seconds], include_seconds: true) : "Not recorded" }
        html.p(class: "round-caption") do
          concat wait[:matched]
          html.plain " of "
          concat wait[:total]
          html.plain " decision pairs matched."
        end
      end
      html.div(class: "round-panel") do
        html.p(class: "eyebrow") { "Later status changes" }
        html.strong("data-oversight": "changes") { @oversight.counts.fetch("hide", 0) + @oversight.counts.fetch("reopen", 0) }
        html.p(class: "round-caption") { "Hides and reopenings." }
      end
      html.div(class: "round-panel") do
        html.p(class: "eyebrow") { "Overturn rate" }
        html.strong("data-oversight": "overturn-rate") { overturns[:rate] ? number_to_percentage(overturns[:rate] * 100, precision: 1) : "Not recorded" }
        html.p(class: "round-caption") do
          concat overturns[:overturned]
          html.plain " of "
          concat overturns[:reviewed]
          html.plain " decisions overturned."
          if overturns[:recorded_in_range].positive?
            html.whitespace
            concat link_to pluralize(overturns[:recorded_in_range], "overturn"), moderation_log_path(**log.filters.merge(decision_action: "overturn")), class: "tool-link"
            html.plain " recorded in range."
          end
        end
      end
    end
    html.p(class: "round-caption") { "Counts include approvals, rejections, hides, reopenings and formal overturns. These are recorded events, not unique submissions, reviewer rankings or review targets. Submissions, trusted creation and content-edit events are excluded." }
    if @oversight.counts.empty?
      html.section(class: "round-panel") do
        html.h2(class: "profile-section-title") { "No recorded review events" }
        html.p { "Choose different dates or a broader content type." }
      end
    end
    html.section(class: "round-panel", "aria-labelledby": "oversight-volume-title") do
      html.h2(id: "oversight-volume-title", class: "profile-section-title") { "Review events by day" }
      maximum = [@oversight.daily.values.max, 1].max
      html.ol(class: "oversight-chart", "aria-label": "Daily review events") do
        @oversight.daily.each do |date, count|
          html.li(title: "#{date}: #{pluralize count, 'event'}") do
            html.span("aria-hidden": "true", style: "height: #{count.fdiv(maximum) * 100}%")
            html.span(class: "sr-only") do
              concat date
              html.plain ": "
              concat pluralize count, "event"
            end
          end
        end
      end
      html.div(class: "oversight-axis") do
        html.time { log.from.iso8601 }
        html.span do
          html.plain "Peak "
          concat pluralize @oversight.daily.values.max, "event"
          html.plain " per day"
        end
        html.time { log.through.iso8601 }
      end
      html.details(class: "oversight-daily-values") do
        html.summary { "Daily values" }
        html.ul do
          @oversight.daily.each do |date, count|
            html.li do
              concat link_to date.iso8601, moderation_log_path(**log.filters.merge(from: date.iso8601, through: date.iso8601)), class: "tool-link"
              html.whitespace
              html.span { pluralize count, "event" }
            end
          end
        end
      end
    end
    html.section(class: "round-panel", "aria-labelledby": "oversight-type-title") do
      html.h2(id: "oversight-type-title", class: "profile-section-title") { "Recorded transitions by content type" }
      html.p(class: "round-caption") { "Open a count to inspect its matching decision records." }
      html.div(class: "data-table") do
        html.table do
          html.thead do
            html.tr do
              html.th(scope: "col") { "Type" }
              %w[approve reject hide reopen overturn].each do |action|
                html.th(scope: "col") { action.titleize }
              end
            end
          end
          html.tbody do
            types.each do |type|
              html.tr do
                html.th(scope: "row") { type.pluralize }
                %w[approve reject hide reopen overturn].each do |action|
                  html.td { link_to @oversight.by_type.fetch([type, action], 0), moderation_log_path(**log.filters.merge(item_type: type, decision_action: action)), class: "tool-link", aria: { label: "#{type.pluralize} #{action}: #{@oversight.by_type.fetch([type, action], 0)} events" } }
                end
              end
            end
          end
        end
      end
    end
    html.section(class: "round-panel", "aria-labelledby": "oversight-definitions-title") do
      html.h2(id: "oversight-definitions-title", class: "profile-section-title") { "What these metrics mean" }
      html.p { "Pending wait runs from a recorded submission or reopening to the next approval or rejection of that same content revision. The decision must fall within the selected dates; its pending entry can be earlier. Missing or inconsistent pairs are excluded from the median and remain in the event counts. The wait measures elapsed calendar time, including handoffs." }
      html.p { "Formal overturn rate tracks approvals, rejections, and hides from these dates that an admin formally overturned via linked decision records as of the report timestamp, including audit-only overturns on refunded shout-outs. Ordinary hides and reopenings without formal linkage describe publication-state changes separately and do not count as overturns." }
    end
  end
end
