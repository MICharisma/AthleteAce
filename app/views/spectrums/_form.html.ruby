output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(form_with(model: spectrum, class: "contents") do |form|
    if spectrum.errors.any?
      html.div(id: "error_explanation", class: "bg-red-50 text-red-500 px-3 py-2 font-medium rounded-md mt-3 mb-5") do
        html.h2 do
          concat pluralize(spectrum.errors.count, "error")
          html.plain " prohibited this spectrum from being saved:"
        end
        html.ul(class: "list-disc ml-6") do
          spectrum.errors.each do |error|
            html.li { error.full_message }
          end
        end
      end
    end
    html.div(class: "my-5") do
      concat form.label :name
      concat form.text_field :name, class: "block shadow-sm rounded-md border border-gray-200 outline-none px-3 py-2 mt-2 w-full"
    end
    html.div(class: "my-5") do
      concat form.label :description
      concat form.text_area :description, rows: 4, class: "block shadow-sm rounded-md border border-gray-200 outline-none px-3 py-2 mt-2 w-full"
    end
    html.div(class: "my-5") do
      concat form.label :low_label, "Label for Low Values"
      concat form.text_field :low_label, class: "block shadow-sm rounded-md border border-gray-200 outline-none px-3 py-2 mt-2 w-full"
      html.p(class: "text-sm text-gray-500 mt-1") { "This label describes the negative end of the spectrum (-100)" }
    end
    html.div(class: "my-5") do
      concat form.label :high_label, "Label for High Values"
      concat form.text_field :high_label, class: "block shadow-sm rounded-md border border-gray-200 outline-none px-3 py-2 mt-2 w-full"
      html.p(class: "text-sm text-gray-500 mt-1") { "This label describes the positive end of the spectrum (500)" }
    end
    html.div(class: "inline") do
      concat form.submit class: "rounded-md px-3.5 py-2.5 bg-blue-600 hover:bg-blue-500 text-white inline-block font-medium cursor-pointer"
      concat link_to "Cancel", spectrum.persisted? ? spectrum_path(spectrum) : spectrums_path, class: "ml-2 rounded-md px-3.5 py-2.5 bg-gray-100 hover:bg-gray-200 inline-block font-medium"
    end
  end)
end
