# frozen_string_literal: true

class Achievements::TargetFields < ApplicationComponent
  register_value_helper :current_ace
  register_value_helper :options_for_select
  register_value_helper :options_from_collection_for_select

  SELECT_CLASS = "block shadow-sm rounded-md border px-3 py-2 mt-2 w-full"

  def initialize(form, achievement, quest_id:)
    @form = form
    @achievement = achievement
    @quest_id = quest_id
  end

  def view_template
    quest_picker
    div(data: { controller: "dynamic-select", dynamic_select_selected_id_value: @achievement.target_id.to_s }) do
      target_picker
      roster_level
    end
  end

  private

  def quest_picker
    div(class: "my-5") do
      @form.label :quest_id, "Add to Quest (optional)"
      choices = options_from_collection_for_select(Quest.visible_to(current_ace), :id, :name, @quest_id)
      @form.select :quest_id, choices, { include_blank: "-- Select a Quest --" },
        class: "block shadow-sm rounded-md border border-gray-400 focus:outline-blue-600 px-3 py-2 mt-2 w-full"
      p(class: "text-sm text-gray-500 mt-1") { "If selected, this achievement will be added to the quest" }
    end
  end

  def target_picker
    div(class: "my-5") do
      @form.label :target_type
      types = Achievement::TARGET_TYPES.map { |type| [ type == "PlayerGroup" ? "Player group" : type, type ] }
      @form.select :target_type, options_for_select(types, @achievement.target_type), {}, class: SELECT_CLASS,
        data: { action: "change->dynamic-select#updateTargetOptions", dynamic_select_target: "targetType" }
    end
    div(class: "my-5") do
      @form.label :target_id
      @form.select :target_id, [], {}, class: SELECT_CLASS, data: { dynamic_select_target: "targetIdSelect" }
    end
  end

  def roster_level
    @form.hidden_field :roster_level, value: "", id: nil
    team = @achievement.target_type == "Team"
    div(class: "achievement-roster-level", hidden: !team, data: { dynamic_select_target: "rosterLevel" }) do
      @form.label :roster_level, t("achievements.form.roster_level")
      levels = Achievement::ROSTER_LEVELS.map do |key, count|
        label = t("achievements.roster_levels.#{key}")
        [ count ? "#{label} (#{count})" : label, key ]
      end
      @form.select :roster_level, levels, { selected: @achievement.roster_level || "mastery" }, disabled: !team
    end
  end
end
