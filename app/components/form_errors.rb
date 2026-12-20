# frozen_string_literal: true

class FormErrors < ApplicationComponent
  def initialize(record, spaced: true, namespace: nil)
    @namespace = namespace
    @record = record
    @spaced = spaced
  end

  def view_template
    return if @record.errors.empty?

    div(id: [ @namespace, "error_explanation" ].compact.join("_"), role: "alert", tabindex: -1, autofocus: @namespace.present?,
      class: [ "bg-red-50 text-red-500 px-3 py-2 font-medium rounded-md mt-3", ("mb-5" if @spaced) ]) do
      h2 { "#{pluralize(@record.errors.count, 'error')} prohibited this #{@record.model_name.human.downcase} from being saved:" }
      ul(class: "list-disc ml-6") do
        @record.errors.each { |error| li { error.full_message } }
      end
    end
  end
end
