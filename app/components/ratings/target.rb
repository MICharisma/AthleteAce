# frozen_string_literal: true

class Ratings::Target < ApplicationComponent
  def initialize(record, editing: false)
    @record = record
    @editing = editing
  end

  def view_template
    title = @record.is_a?(Player) ? @record.display_name : @record.name
    link_to title, @record, class: (@editing ? "text-blue-600 hover:underline" : "text-accent-text hover:underline")
    whitespace
    span(class: (@editing ? "text-gray-500 text-sm" : "text-ink-3 text-sm")) { "(#{@record.model_name.human})" }
  end
end
