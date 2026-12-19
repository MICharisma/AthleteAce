output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(form_with(model: achievement, class: "contents") do |form|
    if achievement.errors.any?
      html.div(id: "error_explanation", class: "bg-red-50 text-red-500 px-3 py-2 font-medium rounded-md mt-3") do
        html.h2 do
          concat pluralize(achievement.errors.count, "error")
          html.plain " prohibited this achievement from being saved:"
        end
        html.ul(class: "list-disc ml-6") do
          achievement.errors.each do |error|
            html.li { error.full_message }
          end
        end
      end
    end
    html.div(class: "my-5") do
      concat form.label :name
      concat form.text_field :name, class: ["block shadow-sm rounded-md border px-3 py-2 mt-2 w-full", {"border-gray-400 focus:outline-blue-600": achievement.errors[:name].none?, "border-red-400 focus:outline-red-600": achievement.errors[:name].any?}]
    end
    html.div(class: "my-5") do
      concat form.label :description
      concat form.textarea :description, rows: 4, class: ["block shadow-sm rounded-md border px-3 py-2 mt-2 w-full", {"border-gray-400 focus:outline-blue-600": achievement.errors[:description].none?, "border-red-400 focus:outline-red-600": achievement.errors[:description].any?}]
    end
    html.div(class: "my-5") do
      concat form.label :quest_id, "Add to Quest (optional)"
      concat form.select :quest_id, options_from_collection_for_select(Quest.visible_to(current_ace), :id, :name, params[:quest_id]), { include_blank: "-- Select a Quest --" }, class: "block shadow-sm rounded-md border border-gray-400 focus:outline-blue-600 px-3 py-2 mt-2 w-full"
      html.p(class: "text-sm text-gray-500 mt-1") { "If selected, this achievement will be added to the quest" }
    end
    html.div("data-controller": "dynamic-select", "data-dynamic-select-selected-id-value": achievement.target_id.to_s) do
      html.div(class: "my-5") do
        concat form.label :target_type
        concat form.select :target_type, options_for_select(Achievement::TARGET_TYPES.map { |type| [type == 'PlayerGroup' ? 'Player group' : type, type] }, achievement.target_type), {}, class: "block shadow-sm rounded-md border px-3 py-2 mt-2 w-full", data: { action: "change->dynamic-select#updateTargetOptions", dynamic_select_target: "targetType" }
      end
      html.div(class: "my-5") do
        concat form.label :target_id
        concat form.select :target_id, [], {}, class: "block shadow-sm rounded-md border px-3 py-2 mt-2 w-full", data: { dynamic_select_target: "targetIdSelect" }
      end
      concat form.hidden_field :roster_level, value: "", id: nil
      html.div(class: "achievement-roster-level", hidden: achievement.target_type != "Team",
        data: { dynamic_select_target: "rosterLevel" }) do
        concat form.label :roster_level, t(".roster_level")
        levels = Achievement::ROSTER_LEVELS.map do |key, count|
            label = t("achievements.roster_levels.#{key}")
            [ count ? "#{label} (#{count})" : label, key ]
          end
        concat form.select :roster_level, levels, { selected: achievement.roster_level || "mastery" }, disabled: achievement.target_type != "Team"
      end
    end
    html.div(class: "inline") { form.submit class: "w-full sm:w-auto rounded-md px-3.5 py-2.5 bg-blue-600 hover:bg-blue-500 text-white inline-block font-medium cursor-pointer" }
  end)
end
