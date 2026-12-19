output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Moderation decisions"
  html.div(class: "moderation-page") do
    concat link_to "Back to queue", moderation_path, class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Moderate" }
        html.h1(class: "page-title") { "Decision log" }
        html.p(class: "round-intro") { @log.reviews_only? ? "Recorded review transitions only." : "Recorded moderation events, including submissions and trusted creation." }
      end
    end
    concat(form_with url: moderation_log_path, method: :get, class: "decision-log-filters" do |form|
      html.div do
        concat form.label :from, "From (UTC)"
        concat form.date_field :from, value: @log.from.iso8601, required: true, max: @log.as_of.to_date.iso8601, class: "account-input"
      end
      html.div do
        concat form.label :through, "Through (UTC)"
        concat form.date_field :through, value: @log.through.iso8601, required: true, max: @log.as_of.to_date.iso8601, class: "account-input"
      end
      html.div do
        concat form.label :item_type, "Content type"
        concat form.select :item_type, Moderation::Policy::QUEUE_TYPES.keys.map { |type| [type.titleize, type] }, { include_blank: "All types", selected: @log.type }, class: "account-input"
      end
      html.div do
        concat form.label :decision_action, "Action"
        concat form.select :decision_action, Moderation::DecisionLog::ACTIONS.map { |action| [action.titleize, action] }, { include_blank: "All actions", selected: @log.action }, class: "account-input"
      end
      html.div do
        concat form.label :actor_id, "Recorded actor"
        concat form.select :actor_id, [["System or deleted account", "unattributed"], *@actors.map { |actor| [actor.handle || "Ace ##{actor.id}", actor.id.to_s] }], { include_blank: "All actors", selected: @log.actor_id }, class: "account-input"
      end
      html.div do
        html.label do
          concat check_box_tag :reviews_only, "1", @log.reviews_only?
          html.plain " Review transitions only"
        end
      end
      html.div(class: "page-actions") do
        concat form.submit "Apply filters", class: "tool-button"
        concat link_to "Clear filters", moderation_log_path, class: "tool-link"
      end
    end)
    html.section("aria-label": "Decision totals", class: "decision-log-totals") do
      html.div do
        html.p(class: "eyebrow") { "Recorded events" }
        html.whitespace
        html.strong { @log.counts.values.sum }
        html.whitespace
      end
      Moderation::DecisionLog::ACTIONS.each do |action|
        html.div do
          html.p(class: "eyebrow") { action.titleize }
          html.whitespace
          html.strong { @log.counts.fetch(action, 0) }
          html.whitespace
        end
      end
    end
    html.p(class: "round-caption") do
      html.plain "Totals cover all matching events, not just this page. "
      concat @log.reviews_only? ? "Review transitions exclude submissions and trusted creation." : "They include trusted creation and resubmissions."
      html.plain " These are not counts of unique posts or reviewer performance."
    end
    html.div(class: "page-actions") do
      concat link_to "Export CSV", moderation_log_path(**@log.filters, format: :csv), class: "tool-button", data: { turbo: false }
      html.p(class: "round-caption") do
        html.plain "All matches, up to "
        concat number_with_delimiter Moderation::DecisionLog::EXPORT_LIMIT
        html.plain " events. Narrow the filters for larger logs."
      end
    end
    if @decisions.any?
      concat render "decisions", decisions: @decisions
      concat raw(@pagy.series_nav) if @pagy.pages > 1
    else
      html.section(class: "round-panel") do
        html.h2 { "No decisions match." }
        html.p { "Choose different dates or filters to see recorded events." }
      end
    end
  end
end
