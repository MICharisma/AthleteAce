output_buffer << Phlex::HTML.render_in(self) do |html|
  if escalation
    html.aside(class: "moderation-notice") do
      html.p { "This case is waiting for an admin." }
      concat link_to "View escalation", escalation_path(escalation), class: "tool-button"
    end
  elsif subject.is_a?(Ace) ? subject.id != current_ace.id : subject.created_by_id != current_ace.id
    html.details(class: "mb-panel round-panel") do
      html.summary(class: "profile-section-title") { "Escalate to admin" }
      html.p(class: "round-caption") do
        html.plain "Capture this case for an admin. "
        concat subject.is_a?(Ace) ? "Account permissions stay unchanged." : "It leaves the normal queue until the escalation is resolved."
        html.plain " Your reason stays private to reviewers who can view the case."
      end
      concat(form_with url: escalations_path do |form|
        concat form.hidden_field :subject_type, value: subject.class.name
        concat form.hidden_field :subject_id, value: subject.id
        concat form.hidden_field :request_key, value: SecureRandom.uuid
        unless subject.is_a?(Ace)
          concat form.hidden_field :revision, value: subject.moderation_revision
          concat form.hidden_field :captured_status, value: subject.moderation_status
        end
        concat form.label :reason, "Escalation reason", for: "escalation-reason"
        concat form.text_area :reason, id: "escalation-reason", required: true, maxlength: 2000, class: "moderation-reason"
        concat form.submit "Escalate to admin", class: "tool-button"
      end)
    end
  end
end
