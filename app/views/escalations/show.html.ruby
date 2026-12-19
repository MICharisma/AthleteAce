output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Escalation: #{@escalation.subject_label}"
  html.div(class: "moderation-page") do
    concat link_to "Back to escalations", escalations_path(status: @escalation.resolved_at? ? "resolved" : "open"), class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.div(class: "moderation-header-meta") do
          html.span(class: "moderation-type-badge") { @subject ? admin_display_for(@subject)[:type_label] : @escalation.subject_type.titleize }
          html.whitespace
          html.span(class: "eyebrow") { @escalation.resolved_at? ? "Resolved" : "Open" }
        end
        html.h1(class: "page-title") { @escalation.subject_label }
      end
    end
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") { "Captured case" }
      html.p { @escalation.reason }
      html.p(class: "round-caption") do
        concat @escalation.requested_by ? ace_identity(@escalation.requested_by) : "Deleted reviewer"
        html.plain " · "
        concat l @escalation.created_at, format: :long
      end
      html.p(class: "round-caption") do
        concat @escalation.captured_status
        concat " · revision #{@escalation.revision}" if @escalation.revision
      end
      html.dl(class: "moderation-fields") do
        fields = @subject ? admin_display_for(@subject)[:fields] : @escalation.snapshot.transform_keys(&:humanize)
        fields.each do |key, value|
          html.dt { key }
          html.dd { value }
        end
      end
      if @subject
        html.div(class: "page-actions") { link_to "Inspect current case", @subject.is_a?(Ace) ? ace_profile_path(@subject) : moderation_item_path(type: @subject.class.name, id: @subject.id), class: "tool-button" }
      else
        html.p { "The original subject no longer exists. Its captured context remains available." }
      end
    end
    if @escalation.resolved_at?
      html.section(class: "round-panel") do
        html.h2(class: "profile-section-title") { "Resolution" }
        html.p { EscalationsController::RESOLUTION_LABELS.fetch(@escalation.resolution) }
        if (superseded = @escalation.resolution_decision&.supersedes_decision)
          html.p(class: "round-caption") do
            html.plain "Overturns "
            concat superseded.action
            html.plain " decision ("
            concat superseded.from_status || "new"
            html.plain " → "
            concat superseded.to_status
            concat " · audit record" if @escalation.resolution_decision.from_status == @escalation.resolution_decision.to_status
            html.plain ") by "
            concat superseded.actor ? ace_identity(superseded.actor) : "System or deleted account"
            html.plain " · "
            concat l superseded.created_at, format: :long
          end
        end
        html.p { @escalation.resolution_reason }
        html.p(class: "round-caption") do
          concat @escalation.resolved_by ? ace_identity(@escalation.resolved_by) : "Deleted admin"
          html.plain " · "
          concat l @escalation.resolved_at, format: :long
        end
      end
    elsif @can_resolve
      html.section(class: "round-panel") do
        html.h2(class: "profile-section-title") { "Admin resolution" }
        if @escalation.subject_type == "Ace"
          html.p { "Resolve this handoff without changing account permissions. Use the current profile for any separate warning or mute." }
        elsif !@current_content
          html.p { "The content changed or disappeared. Only closing without changes is available. Inspect the current case before taking further action." }
        end
        concat(form_with url: escalation_path(@escalation), method: :patch do |form|
          concat form.hidden_field :version, value: @escalation.lock_version
          concat form.label :resolution, "Resolution"
          concat form.select :resolution, @resolutions.map { |value, label| [ label, value ] }, {}, class: "account-input"
          concat form.label :reason, "Resolution reason"
          concat form.text_area :reason, required: true, maxlength: 2000, class: "moderation-reason"
          html.p(class: "round-caption") { "Decision reasons can be visible to the content author through normal moderation history. Hiding a live shout-out returns its full bid as credit. Refunded posts cannot be republished for free." }
          concat form.submit "Resolve escalation", class: "tool-button"
        end)
      end
    else
      html.section(class: "round-panel") do
        html.p { @own_report ? "Another admin must decide your report." : current_ace.admin? ? "Another admin must resolve an escalation you requested." : "An admin must resolve this escalation." }
      end
    end
  end
end
