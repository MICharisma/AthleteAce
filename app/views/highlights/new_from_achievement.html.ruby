output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Add Achievement to Quest"
  html.div(class: "mx-auto md:w-2/3 w-full") do
    html.div(class: "mx-auto") do
      if notice.present?
        html.p(class: "py-2 px-3 bg-green-50 mb-5 text-green-500 font-medium rounded-md inline-block", id: "notice") { notice }
      end
      html.h1(class: "font-bold text-3xl mb-5") { "Add Achievement to Quest" }
      html.div(class: "bg-white shadow-md rounded-lg p-6 mb-6") do
        html.h2(class: "font-bold text-xl mb-4") { "Achievement Details" }
        html.div(class: "mb-4") do
          html.strong(class: "block font-medium mb-1") { "Name:" }
          concat @achievement.name
        end
        html.div(class: "mb-4") do
          html.strong(class: "block font-medium mb-1") { "Description:" }
          concat @achievement.description
        end
        html.div(class: "mb-4") do
          html.strong(class: "block font-medium mb-1") { "Target:" }
          concat link_to_name @achievement.target
        end
      end
      concat(form_with(model: @highlight, url: highlights_path, class: "contents") do |form|
        if @highlight.errors.any?
          html.div(id: "error_explanation", class: "bg-red-50 text-red-500 px-3 py-2 font-medium rounded-md mt-3 mb-5") do
            html.h2 do
              concat pluralize(@highlight.errors.count, "error")
              html.plain " prohibited this highlight from being saved:"
            end
            html.ul(class: "list-disc ml-6") do
              @highlight.errors.each do |error|
                html.li { error.full_message }
              end
            end
          end
        end
        concat form.hidden_field :achievement_id, value: @achievement.id
        html.div(class: "my-5") do
          concat form.label :quest_id, "Select Quest"
          concat form.collection_select :quest_id, @available_quests, :id, :name,
            { prompt: "-- Select a Quest --" },
            { class: "block shadow-sm rounded-md border border-gray-400 focus:outline-blue-600 px-3 py-2 mt-2 w-full" }
        end
        html.div(class: "my-5") do
          concat form.label :position, "Position (optional)"
          concat form.number_field :position, class: "block shadow-sm rounded-md border border-gray-400 focus:outline-blue-600 px-3 py-2 mt-2 w-full"
          html.p(class: "text-sm text-gray-500 mt-1") { "Order in which this achievement appears in the quest" }
        end
        html.div(class: "my-5") do
          html.div(class: "flex items-center") do
            concat form.check_box :required, checked: true, class: "h-4 w-4 text-blue-600 focus:ring-blue-500 border-gray-300 rounded mr-2"
            concat form.label :required, "Required Achievement", class: "font-medium"
          end
          html.p(class: "text-sm text-gray-500 mt-1") { "If checked, this achievement must be completed to finish the quest" }
        end
        html.div(class: "inline") do
          concat form.submit "Add to Quest", class: "rounded-md px-3.5 py-2.5 bg-blue-600 hover:bg-blue-500 text-white inline-block font-medium cursor-pointer"
          concat link_to "Back to Achievements", achievements_path, class: "ml-2 rounded-md px-3.5 py-2.5 bg-gray-100 hover:bg-gray-50 inline-block font-medium"
        end
      end)
    end
  end
end
