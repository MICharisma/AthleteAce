# frozen_string_literal: true

class Moderation::EscalationEntry < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith
  register_value_helper :current_ace

  def initialize(subject:, escalation:)
    @subject = subject
    @escalation = escalation
  end

  def view_template
    if @escalation
      pending_case
    elsif !own_case?
      escalation_form
    end
  end

  private

  def pending_case
    aside(class: "moderation-notice") do
      p { "This case is waiting for an admin." }
      link_to "View escalation", escalation_path(@escalation), class: "tool-button"
    end
  end

  def own_case?
    (@subject.is_a?(Ace) ? @subject.id : @subject.created_by_id) == current_ace.id
  end

  def escalation_form
    details(class: "mb-panel round-panel") do
      summary(class: "profile-section-title") { "Escalate to admin" }
      p(class: "round-caption") do
        plain "Capture this case for an admin. "
        plain @subject.is_a?(Ace) ? "Account permissions stay unchanged." : "It leaves the normal queue until the escalation is resolved."
        plain " Your reason stays private to reviewers who can view the case."
      end
      form_with url: escalations_path do |form|
        form.hidden_field :subject_type, value: @subject.class.name
        form.hidden_field :subject_id, value: @subject.id
        form.hidden_field :request_key, value: SecureRandom.uuid
        unless @subject.is_a?(Ace)
          form.hidden_field :revision, value: @subject.moderation_revision
          form.hidden_field :captured_status, value: @subject.moderation_status
        end
        form.label :reason, "Escalation reason", for: "escalation-reason"
        form.text_area :reason, id: "escalation-reason", required: true, maxlength: 2000, class: "moderation-reason"
        form.submit "Escalate to admin", class: "tool-button"
      end
    end
  end
end
