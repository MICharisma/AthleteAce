output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Multiple Choice Training"
  html.div(class: "max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-8") do
    html.div(class: "flex items-center justify-between mb-8") do
      html.h1(class: "text-3xl font-bold text-gray-900") { "Multiple Choice Training" }
      concat(link_to strength_path, class: "text-blue-600 hover:text-blue-800 flex items-center" do
        html.svg(xmlns: "http://www.w3.org/2000/svg", class: "h-5 w-5 mr-1", viewBox: "0 0 20 20", fill: "currentColor") do |svg|
          svg.path("fill-rule": "evenodd", d: "M9.707 16.707a1 1 0 01-1.414 0l-6-6a1 1 0 010-1.414l6-6a1 1 0 011.414 1.414L5.414 9H17a1 1 0 110 2H5.414l4.293 4.293a1 1 0 010 1.414z", "clip-rule": "evenodd")
        end
        html.plain "Back to Training Hub"
      end)
    end
    if notice.present?
      html.div(class: "#{notice.include?("Correct") ? "bg-green-100 text-green-800" : "bg-red-100 text-red-800"} p-4 rounded-md mb-6") { notice }
    end
    html.div(class: "bg-white shadow-lg rounded-lg overflow-hidden mb-8") do
      html.div(class: "p-6") do
        html.h2(class: "text-xl font-semibold text-gray-800 mb-4") { "Who is this athlete?" }
        if (url = player_portrait_url(@correct_player))
          html.div(class: "flex justify-center mb-6") do
            html.img(src: url.to_s, alt: "Athlete photo", class: "h-64 w-64 object-cover rounded-lg shadow-md")
          end
        else
          html.div(class: "flex justify-center mb-6 bg-gray-200 h-64 w-64 mx-auto rounded-lg flex items-center justify-center") do
            html.span(class: "text-gray-500 text-lg") { "No photo available" }
          end
        end
        html.div(class: "text-center mb-6") do
          html.div(class: "text-lg font-medium text-gray-600 mb-1") do
            if @correct_player.team.present?
              html.plain "Team: "
              concat @correct_player.team.name
            end
          end
          html.div(class: "text-md text-gray-500") do
            if @correct_player.current_position.present?
              html.plain "Position: "
              concat @correct_player.current_position
            end
          end
        end
        concat(form_with url: check_answer_path, method: :post, class: "space-y-4" do |f|
          concat f.hidden_field :player_id, value: @correct_player.id
          html.div(class: "grid grid-cols-1 gap-3") do
            @options.each do |player|
              html.label(class: "relative flex items-center justify-between p-4 bg-gray-50 hover:bg-gray-100 border border-gray-200 rounded-lg cursor-pointer transition-colors") do
                concat f.radio_button :selected_id, player.id, class: "h-5 w-5 text-blue-600 focus:ring-blue-500 border-gray-300"
                html.span(class: "ml-3 block text-lg font-medium text-gray-700 flex-grow") { player.name }
              end
            end
          end
          html.div(class: "flex justify-center mt-6") { f.submit "Submit Answer", class: "py-2 px-6 bg-blue-600 hover:bg-blue-700 text-white font-medium rounded-md shadow-sm focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 transition-colors" }
        end)
      end
    end
    html.div(class: "bg-blue-50 border border-blue-200 rounded-lg p-6") do
      html.h3(class: "text-lg font-semibold text-blue-800 mb-2") { "Training Tips" }
      html.ul(class: "list-disc pl-5 text-blue-700 space-y-1") do
        html.li { "Look for visual cues that might help you remember the athlete" }
        html.li { "Associate the athlete with their team colors or logo" }
        html.li { "Try to recall recent news or achievements about the athlete" }
        html.li { "Practice regularly to build long-term memory" }
      end
    end
  end
end
