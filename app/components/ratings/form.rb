# frozen_string_literal: true

class Ratings::Form < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith

  INPUT_CLASS = "block shadow-sm rounded-md border border-gray-200 outline-none px-3 py-2 mt-2 w-full"

  private

  def errors(record)
    return if record.errors.empty?

    div(id: "error_explanation", class: "bg-red-50 text-red-500 px-3 py-2 font-medium rounded-md mt-3 mb-5") do
      h2 { "#{pluralize(record.errors.count, 'error')} prohibited this #{record.model_name.human.downcase} from being saved:" }
      ul(class: "list-disc ml-6") do
        record.errors.each { |error| li { error.full_message } }
      end
    end
  end

  def field(form, key, label = nil, hint: nil)
    div(class: "my-5") do
      form.label key, label
      yield
      p(class: "text-sm text-gray-500 mt-1") { hint } if hint
    end
  end

  def actions(form, cancel, save: nil)
    div(class: "inline") do
      form.submit save, class: "rounded-md px-3.5 py-2.5 bg-blue-600 hover:bg-blue-500 text-white inline-block font-medium cursor-pointer"
      link_to "Cancel", cancel, class: "ml-2 rounded-md px-3.5 py-2.5 bg-gray-100 hover:bg-gray-200 inline-block font-medium"
    end
  end
end
