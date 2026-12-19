# frozen_string_literal: true

class Moderation::ProposalFields < ApplicationComponent
  register_output_helper :hidden_field_tag
  register_output_helper :check_box_tag
  register_output_helper :label_tag
  register_output_helper :text_field_tag
  register_output_helper :text_area_tag
  register_output_helper :number_field_tag

  def initialize(item:, fields:)
    @item = item
    @fields = fields
  end

  def view_template
    @fields.each do |field|
      field == "required" ? required_achievement : proposal_field(field)
    end
  end

  private

  def required_achievement
    label(class: "mb-field-checkbox") do
      hidden_field_tag "proposal[required]", "0"
      check_box_tag "proposal[required]", "1", @item.required?, id: "proposal_required"
      span { "Required achievement" }
    end
  end

  def proposal_field(field)
    div(class: "mb-field-group") do
      id = "proposal_#{field}"
      name = "proposal[#{field}]"
      label_tag id, field.humanize
      case field
      when "description"
        text_area_tag name, @item.description, id: id, rows: 3, class: "mb-input"
      when "position"
        number_field_tag name, @item.position, id: id, min: 0, class: "mb-input"
      else
        text_field_tag name, @item.public_send(field), id: id, class: "mb-input"
      end
    end
  end
end
