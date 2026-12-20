# frozen_string_literal: true

class Moderation::ContentReports < Moderation::ReviewPage
  include Phlex::Rails::Helpers::TurboFrameTag
  register_value_helper :admin_display_for

  def view_template
    super do
      turbo_frame_tag "content-reports", class: "index-results" do
        frame_messages
        yield
      end
    end
  end

  def heading(count)
    render PageHeading.new("Content reports", eyebrow: "Moderate") do
      p(class: "round-intro") { pluralize(count, "reported item") }
    end
  end

  def queue(entries)
    if entries.any?
      div(class: "moderation-list") { entries.each { |entry| reported_item entry } }
    else
      div(class: "round-panel") { h2 { "No open content reports." } }
    end
  end

  private

  def reported_item(entry)
    display = admin_display_for(entry.subject)
    article(class: "moderation-row") do
      div do
        div(class: "moderation-header-meta") do
          span(class: "moderation-type-badge") { display[:type_label] }
          whitespace
          span(class: "eyebrow") { "#{pluralize(entry.open_count, "open report")} · #{entry.reasons.join(", ")}" }
        end
        h2 { display[:title] }
        case_fields display[:fields] if display[:fields].any?
      end
      div(class: "page-actions") do
        decision entry, "Keep live", action: "keep", reason: "Reviewed and kept live", classes: "tool-button"
        decision entry, "Hide", action: "hide", reason: "Hidden after report review", classes: "game-button"
      end
    end
  end

  def decision(entry, label, action:, reason:, classes:)
    revision = entry.subject.respond_to?(:moderation_revision) ? entry.subject.moderation_revision : 1
    button_to label, moderate_content_report_path(subject_type: entry.subject_type, id: entry.subject_id),
      method: :patch, class: classes,
      params: { report_action: action, revision: revision, last_report_id: entry.latest_report_id, internal_reason: reason }
  end
end
