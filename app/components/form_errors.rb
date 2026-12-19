# frozen_string_literal: true

class FormErrors < ApplicationComponent
  def initialize(record, spaced: true)
    @record = record
    @spaced = spaced
  end

  def view_template
    return if @record.errors.empty?

    div(id: "error_explanation", class: [ "bg-red-50 text-red-500 px-3 py-2 font-medium rounded-md mt-3", ("mb-5" if @spaced) ]) do
      h2 { "#{pluralize(@record.errors.count, 'error')} prohibited this #{@record.model_name.human.downcase} from being saved:" }
      ul(class: "list-disc ml-6") do
        @record.errors.each { |error| li { error.full_message } }
      end
    end
  end
end
