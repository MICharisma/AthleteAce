output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(form_with(model: rating, url: url, class: "contents") do |form|
    if rating.errors.any?
      html.div(id: "error_explanation", class: "bg-red-50 text-red-500 px-3 py-2 font-medium rounded-md mt-3 mb-5") do
        html.h2 do
          concat pluralize(rating.errors.count, "error")
          html.plain " prohibited this rating from being saved:"
        end
        html.ul(class: "list-disc ml-6") do
          rating.errors.each do |error|
            html.li { error.full_message }
          end
        end
      end
    end
    if local_assigns[:spectrum].nil?
      html.div(class: "my-5") do
        concat form.label :spectrum_id, "Select Spectrum"
        concat form.collection_select :spectrum_id, Spectrum.visible_to(current_ace).order(:name), :id, :name,
          { prompt: "-- Select a Spectrum --" },
          { class: "block shadow-sm rounded-md border border-gray-200 outline-none px-3 py-2 mt-2 w-full" }
      end
    else
      concat form.hidden_field :spectrum_id, value: spectrum.id
      html.div(class: "my-5") do
        html.h2(class: "font-semibold text-xl mb-2") { spectrum.name }
        html.p(class: "text-gray-600 mb-4") { spectrum.description }
      end
    end
    html.div(class: "my-5") do
      concat form.label :value, "Your Rating (-100 to 500)"
      html.div(class: "flex items-center space-x-4 mt-2") do
        html.span(class: "text-red-500 text-sm") { local_assigns[:spectrum]&.low_label || "Low" }
        concat form.range_field :value, min: Rating::SCALE.minimum, max: Rating::SCALE.maximum, step: Rating::SCALE.fine_step, value: rating.value || Rating::SCALE.neutral_value,
          class: "w-full h-2 bg-gray-200 rounded-lg appearance-none cursor-pointer",
          data: { action: "input->rating#updateValue" }
        html.span(class: "text-green-500 text-sm") { local_assigns[:spectrum]&.high_label || "High" }
      end
      html.div(class: "text-center mt-2") do
        html.span(id: "rating-value", class: "font-bold text-lg") { rating.value || 0 }
      end
    end
    html.div(class: "my-5") do
      concat form.label :notes, "Notes (Optional)"
      concat form.text_area :notes, rows: 3, class: "block shadow-sm rounded-md border border-gray-200 outline-none px-3 py-2 mt-2 w-full"
      html.p(class: "text-sm text-gray-500 mt-1") { "Add any additional thoughts or context for your rating" }
    end
    html.div(class: "inline") do
      concat form.submit "Save Rating", class: "rounded-md px-3.5 py-2.5 bg-blue-600 hover:bg-blue-500 text-white inline-block font-medium cursor-pointer"
      concat link_to "Cancel", cancel_path, class: "ml-2 rounded-md px-3.5 py-2.5 bg-gray-100 hover:bg-gray-200 inline-block font-medium"
    end
  end)
  html.script do
    html.raw html.safe(<<~'JS')
      document.addEventListener("turbo:load", function() {
        const rangeInput = document.querySelector('input[type="range"]');
        const valueDisplay = document.getElementById('rating-value');

        if (rangeInput && valueDisplay) {
          rangeInput.addEventListener('input', function() {
            valueDisplay.textContent = this.value;
          });
        }
      });
    JS
  end
end
