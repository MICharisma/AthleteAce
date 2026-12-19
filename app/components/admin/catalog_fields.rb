# frozen_string_literal: true

class Admin::CatalogFields < ApplicationComponent
  register_value_helper :options_for_select
  register_output_helper :label_tag
  register_output_helper :select_tag
  register_output_helper :text_field_tag
  register_output_helper :text_area_tag
  register_output_helper :number_field_tag
  register_output_helper :date_field_tag

  def initialize(fields, values)
    @fields = fields
    @values = values
  end

  def view_template
    @fields.each do |field|
      div do
        label_tag "record_#{field}", field.humanize
        control field, @values[field]
      end
    end
  end

  private

  def control(field, value)
    name = "record[#{field}]"
    id = "record_#{field}"
    if Admin::EditCatalog::ARRAYS.include?(field)
      multiline field, value
    elsif field == "active"
      states = [ [ "Unknown", "unknown" ], [ "Active", "true" ], [ "Inactive", "false" ] ]
      select_tag name, options_for_select(states, value.nil? ? "unknown" : value.to_s), id: id, class: "account-input"
    elsif field == "birthdate"
      date_field_tag name, value, id: id, class: "account-input"
    elsif Admin::EditCatalog::YEARS.include?(field)
      number_field_tag name, value, id: id, min: 1000, max: 9999, step: 1, class: "account-input"
    else
      limit = field.end_with?("url") ? 2048 : field == "abbreviation" ? 16 : 100
      text_field_tag name, value, id: id, maxlength: limit, class: "account-input"
    end
  end

  def multiline(field, value)
    text_area_tag "record[#{field}]", value.is_a?(Array) ? value.join("\n") : value, id: "record_#{field}", rows: field == "bio" ? 5 : 3, class: "moderation-reason"
    unit = { "bio" => "paragraph", "photo_urls" => "URL" }.fetch(field, "nickname")
    p(class: "round-caption") { "One #{unit} per line." }
  end
end
