output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(form_with(model: quest, class: "contents") do |form|
    if quest.errors.any?
      html.div(id: "error_explanation", class: "bg-red-50 text-red-500 px-3 py-2 font-medium rounded-md mt-3") do
        html.h2 do
          concat pluralize(quest.errors.count, "error")
          html.plain " prohibited this quest from being saved:"
        end
        html.ul(class: "list-disc ml-6") do
          quest.errors.each do |error|
            html.li { error.full_message }
          end
        end
      end
    end
    html.div(class: "my-5") do
      concat form.label :name
      concat form.text_field :name, class: ["block shadow-sm rounded-md border px-3 py-2 mt-2 w-full", {"border-gray-400 focus:outline-blue-600": quest.errors[:name].none?, "border-red-400 focus:outline-red-600": quest.errors[:name].any?}]
    end
    html.div(class: "my-5") do
      concat form.label :description
      concat form.textarea :description, rows: 4, class: ["block shadow-sm rounded-md border px-3 py-2 mt-2 w-full", {"border-gray-400 focus:outline-blue-600": quest.errors[:description].none?, "border-red-400 focus:outline-red-600": quest.errors[:description].any?}]
    end
    html.div(class: "inline") { form.submit class: "w-full sm:w-auto rounded-md px-3.5 py-2.5 bg-blue-600 hover:bg-blue-500 text-white inline-block font-medium cursor-pointer" }
  end)
end
