# frozen_string_literal: true

class Admin::CorrectionsPage < Admin::Page
  include Phlex::Rails::Helpers::FormWith

  register_value_helper :l
  register_value_helper :catalog_kind
  register_value_helper :catalog_value

  def history(count, pending:)
    heading "Correction history", eyebrow: "Admin · Sports data" do
      p do
        plain pluralize count, "recorded edit"
        plain " without a reason" if pending
      end
    end
    div(class: "page-actions") do
      link_to "Sports data", admin_catalog_records_path, class: "tool-button"
      link_to pending ? "Show all edits" : "Reasons not supplied", admin_catalog_edits_path(pending: pending ? nil : "1"), class: "tool-link"
    end
    p(class: "round-caption") { "Newest edits first. Each save has its own record. A saved correction may still need to be copied into the seed sources." }
  end

  def edits(edits, pagy)
    render Admin::CorrectionList.new(edits)
    section(class: "round-panel") { p { "No matching edits." } } if edits.empty?
    pagination pagy
  end

  def record(edit)
    link_to "Correction history", admin_catalog_edits_path, class: "tool-link"
    heading edit.record_name, eyebrow: "Admin · Sports data · Edit ##{edit.id}" do
      p { "#{edit.actor_name} · #{l edit.created_at, format: :long}" }
      p(class: "round-caption") { "#{edit.record_type} · #{edit.entity_code.presence || 'No entity code'} · Record ##{edit.record_id}" }
    end
  end

  def changes(edit)
    render RoundPanel.new("Saved changes") do
      p { "Created a new #{edit.record_type.downcase}. There was no previous record." } if edit.before_values.empty?
      edit.after_values.each do |field, value|
        div(class: "catalog-change") do
          h3 { field.humanize }
          dl(class: "catalog-diff") do
            change_value "Before", edit.before_values[field]
            change_value "After", value
          end
        end
      end
    end
  end

  def explanation(edit, author:, reason:)
    render RoundPanel.new("Reason") do
      if edit.reason.present?
        p(class: "catalog-reason") { edit.reason }
        p(class: "round-caption") { "Supplied #{l edit.reason_supplied_at, format: :long}. This explanation belongs to edit ##{edit.id}." }
      else
        p { "Reason not supplied" }
        if author
          reason_form edit, reason
        else
          p(class: "round-caption") { "The admin who made this edit can add the reason." }
        end
      end
    end
  end

  private

  def change_value(label, value)
    div do
      dt { label }
      dd { catalog_value value }
    end
  end

  def reason_form(edit, reason)
    form_with url: admin_catalog_edit_path(edit), method: :patch, class: "people-actions" do |form|
      div do
        form.label :reason, "Why did you make this change?"
        form.text_area :reason, value: reason.is_a?(String) ? reason : nil, required: true, maxlength: 2000, rows: 4, class: "moderation-reason"
      end
      p(class: "round-caption") { "Your change is already saved. Add a reason now or return to this edit later. The submitted reason stays with this edit." }
      div(class: "page-actions") do
        form.submit "Save reason", class: "tool-button"
        link_to "Skip for now", admin_catalog_records_path(kind: catalog_kind(edit)), class: "tool-link"
      end
    end
  end
end
