# frozen_string_literal: true

class Quests::Editor < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith

  def initialize(title)
    @title = title
  end

  def view_template
    div(class: "md:w-2/3 w-full") do
      h1(class: "font-bold text-4xl") { @title }
      yield
    end
  end

  def fields(record)
    form_with model: record, class: "contents" do |form|
      render FormErrors.new(record, spaced: false)
      div(class: "my-5") do
        form.label :name
        form.text_field :name, class: input_style(record, :name)
      end
      div(class: "my-5") do
        form.label :description
        form.textarea :description, rows: 4, class: input_style(record, :description)
      end
      yield form if block_given?
      div(class: "inline") do
        form.submit class: "w-full sm:w-auto rounded-md px-3.5 py-2.5 bg-blue-600 hover:bg-blue-500 text-white inline-block font-medium cursor-pointer"
      end
    end
  end

  def return_link(title, path)
    link_to title, path, class: "w-full sm:w-auto text-center mt-2 sm:mt-0 sm:ml-2 rounded-md px-3.5 py-2.5 bg-gray-100 hover:bg-gray-50 inline-block font-medium"
  end

  private

  def input_style(record, field)
    border = record.errors[field].any? ? "border-red-400 focus:outline-red-600" : "border-gray-400 focus:outline-blue-600"
    [ "block shadow-sm rounded-md border px-3 py-2 mt-2 w-full", border ]
  end
end
