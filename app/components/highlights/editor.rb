# frozen_string_literal: true

class Highlights::Editor < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith
  register_output_helper :link_to_name

  INPUT_CLASS = "block shadow-sm rounded-md border border-gray-400 focus:outline-blue-600 px-3 py-2 mt-2 w-full"

  def initialize(highlight, title: "Add Achievement to Quest", notice: nil)
    @highlight = highlight
    @title = title
    @notice = notice
  end

  def view_template
    div(class: "mx-auto md:w-2/3 w-full") do
      div(class: "mx-auto") do
        p(class: "py-2 px-3 bg-green-50 mb-5 text-green-500 font-medium rounded-md inline-block", id: "notice") { @notice } if @notice.present?
        h1(class: "font-bold text-3xl mb-5") { @title }
        yield
      end
    end
  end

  def details_for(record)
    div(class: "bg-white shadow-md rounded-lg p-6 mb-6") do
      h2(class: "font-bold text-xl mb-4") { "#{record.model_name.human} Details" }
      detail("Name:") { plain record.name }
      detail("Description:") { plain record.description.to_s }
      detail("Target:") { link_to_name record.target } if record.is_a?(Achievement)
    end
  end

  def for_quest(quest, achievements: nil)
    form_with model: [ quest, @highlight ], class: "contents" do |form|
      render FormErrors.new(@highlight)
      choice form, :achievement_id, "Select Achievement", achievements, "-- Select an Achievement --" if achievements
      settings form
      actions form, "Back to Quest", quest
    end
  end

  def for_achievement(achievement, quests)
    form_with model: @highlight, url: highlights_path, class: "contents" do |form|
      render FormErrors.new(@highlight)
      form.hidden_field :achievement_id, value: achievement.id
      choice form, :quest_id, "Select Quest", quests, "-- Select a Quest --"
      settings form
      actions form, "Back to Achievements", achievements_path
    end
  end

  private

  def detail(label)
    div(class: "mb-4") do
      strong(class: "block font-medium mb-1") { label }
      yield
    end
  end

  def choice(form, key, label, records, prompt)
    div(class: "my-5") do
      form.label key, label
      form.collection_select key, records, :id, :name, { prompt: prompt }, { class: INPUT_CLASS }
    end
  end

  def settings(form)
    div(class: "my-5") do
      form.label :position, "Position (optional)"
      form.number_field :position, class: INPUT_CLASS
      p(class: "text-sm text-gray-500 mt-1") { "Order in which this achievement appears in the quest" }
    end
    div(class: "my-5") do
      div(class: "flex items-center") do
        form.check_box :required, class: "h-4 w-4 text-blue-600 focus:ring-blue-500 border-gray-300 rounded mr-2"
        form.label :required, "Required Achievement", class: "font-medium"
      end
      p(class: "text-sm text-gray-500 mt-1") { "If checked, this achievement must be completed to finish the quest" }
    end
  end

  def actions(form, label, path)
    div(class: "inline") do
      form.submit(@highlight.persisted? ? "Save" : "Add to Quest", class: "rounded-md px-3.5 py-2.5 bg-blue-600 hover:bg-blue-500 text-white inline-block font-medium cursor-pointer")
      link_to label, path, class: "ml-2 rounded-md px-3.5 py-2.5 bg-gray-100 hover:bg-gray-50 inline-block font-medium"
    end
  end
end
