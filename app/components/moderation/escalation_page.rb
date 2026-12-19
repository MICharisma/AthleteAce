# frozen_string_literal: true

class Moderation::EscalationPage < Moderation::ReviewPage
  include Phlex::Rails::Helpers::FormWith

  register_value_helper :admin_display_for
  register_value_helper :current_ace

  def initialize(escalation, subject)
    @escalation = escalation
    @subject = subject
  end

  def heading
    link_to "Back to escalations", escalations_path(status: @escalation.resolved_at? ? "resolved" : "open"), class: "tool-link"
    header(class: "browse-header") do
      div do
        div(class: "moderation-header-meta") do
          span(class: "moderation-type-badge") { @subject ? subject_display[:type_label] : @escalation.subject_type.titleize }
          whitespace
          span(class: "eyebrow") { @escalation.resolved_at? ? "Resolved" : "Open" }
        end
        h1(class: "page-title") { @escalation.subject_label }
      end
    end
  end

  def captured_case
    section(class: "round-panel") do
      h2(class: "profile-section-title") { "Captured case" }
      p { @escalation.reason }
      p(class: "round-caption") { byline @escalation.requested_by, "Deleted reviewer", @escalation.created_at }
      p(class: "round-caption") do
        plain @escalation.captured_status.to_s
        plain " · revision #{@escalation.revision}" if @escalation.revision
      end
      dl(class: "moderation-fields") do
        fields = @subject ? subject_display[:fields] : @escalation.snapshot.transform_keys(&:humanize)
        fields.each do |key, value|
          dt { key }
          dd { value }
        end
      end
      if @subject
        div(class: "page-actions") { link_to "Inspect current case", subject_path, class: "tool-button" }
      else
        p { "The original subject no longer exists. Its captured context remains available." }
      end
    end
  end

  def resolution
    section(class: "round-panel") do
      h2(class: "profile-section-title") { "Resolution" }
      p { EscalationsController::RESOLUTION_LABELS.fetch(@escalation.resolution) }
      decision = @escalation.resolution_decision
      if decision&.supersedes_decision
        superseded decision.supersedes_decision, audit: decision.from_status == decision.to_status
      end
      p { @escalation.resolution_reason }
      p(class: "round-caption") { byline @escalation.resolved_by, "Deleted admin", @escalation.resolved_at }
    end
  end

  def resolution_form(resolutions, current_content:)
    section(class: "round-panel") do
      h2(class: "profile-section-title") { "Admin resolution" }
      if @escalation.subject_type == "Ace"
        p { "Resolve this handoff without changing account permissions. Use the current profile for any separate warning or mute." }
      elsif !current_content
        p { "The content changed or disappeared. Only closing without changes is available. Inspect the current case before taking further action." }
      end
      form_with url: escalation_path(@escalation), method: :patch do |form|
        form.hidden_field :version, value: @escalation.lock_version
        form.label :resolution, "Resolution"
        form.select :resolution, resolutions.map { |value, label| [ label, value ] }, {}, class: "account-input"
        form.label :reason, "Resolution reason"
        form.text_area :reason, required: true, maxlength: 2000, class: "moderation-reason"
        p(class: "round-caption") { "Decision reasons can be visible to the content author through normal moderation history. Hiding a live shout-out returns its full bid as credit. Refunded posts cannot be republished for free." }
        form.submit "Resolve escalation", class: "tool-button"
      end
    end
  end

  def handoff(own_report:)
    section(class: "round-panel") do
      p { own_report ? "Another admin must decide your report." : current_ace.admin? ? "Another admin must resolve an escalation you requested." : "An admin must resolve this escalation." }
    end
  end

  private

  def subject_display
    @subject_display ||= admin_display_for(@subject)
  end

  def subject_path
    return ace_profile_path(@subject) if @subject.is_a?(Ace)

    moderation_item_path(type: @subject.class.name, id: @subject.id)
  end
end
