# frozen_string_literal: true

class Admin::ContentTable < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID

  register_value_helper :truncate
  register_value_helper :polymorphic_path
  register_value_helper :edit_polymorphic_path
  register_output_helper :icon_for_resource
  register_output_helper :entity_link
  register_output_helper :status_badge

  def initialize(records, escalations)
    @records = records
    @escalations = escalations
  end

  def view_template
    render Admin::DataTable.new("Content", "Status", "Creator", "Updated", "Actions", scope: "col", responsive: true) do
      @records.each do |record|
        tr(id: "content_#{dom_id(record)}") do
          cell("Content") { identity record }
          cell("Status") { status record }
          cell("Creator") { creator record.created_by }
          cell("Updated") { updated record.updated_at.utc }
          cell("Actions", classes: "page-actions") { actions record }
        end
      end
    end
  end

  private

  def cell(label, classes: nil)
    td(data: { label: label }) { div(class: classes) { yield } }
  end

  def identity(record)
    p(class: "eyebrow") do
      icon_for_resource record.model_name.singular, size: 16
      whitespace
      plain record.model_name.human
    end
    link_to record.name, polymorphic_path(record, side: "admin"), class: "content-catalog-name"
    p(class: "round-caption") { truncate record.description, length: 160 } if record.description.present?
    case record
    when Spectrum
      p(class: "round-caption") { "#{record.low_label} to #{record.high_label}" }
    when Achievement
      entity_link record.target
    end
  end

  def status(record)
    status_badge record.moderation_status
    p(class: "round-caption") { "Revision #{record.moderation_revision}" }
    if (escalation = @escalations[[ record.class.name, record.id ]])
      link_to "Open escalation", escalation_path(escalation), class: "tool-link"
    end
  end

  def creator(ace)
    if ace
      link_to ace.public_name, admin_person_path(ace)
      p(class: "round-caption") { ace.handle }
    else
      span(class: "round-caption") { "System or deleted account" }
    end
  end

  def updated(timestamp)
    time(datetime: timestamp.iso8601) { timestamp.strftime("%b %-d, %Y") }
    p(class: "round-caption") { timestamp.strftime("%H:%M UTC") }
  end

  def actions(record)
    link_to "Edit", edit_polymorphic_path(record, side: "admin"), class: "tool-button", aria: { label: "Edit #{record.name}" }
    path = moderation_item_path(type: record.class.name, id: record.id, queue_status: record.moderation_status, item_type: record.class.name)
    link_to "Review & history", path, class: "tool-button", aria: { label: "Review and history for #{record.name}" }
  end
end
