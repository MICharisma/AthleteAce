output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div(id: "#{game_type}_page_root", class: "relative", data: {
      controller: "game",
      game_game_type_value: game_type,
      game_frame_id_value: "#{game_type}_game_frame",
      game_subject_type_value: (game_type == "team_match" ? "Player" : "Team"),
      game_answer_type_value: (game_type == "team_match" ? "Team" : "Division")
    }) do
    concat(turbo_frame_tag "#{game_type}_game_frame" do
      concat render content_partial,
        subject: subject,
        correct_answer: correct_answer,
        choices: choices
    end)
    concat game_attempts_container(game_type)
  end
  html.template(id: "attempt-template") do
    html.div(class: "attempt-card border rounded-lg overflow-hidden shadow-sm") do
      html.div(class: "attempt-subject-part p-3 bg-gray-50") do
        html.div(class: "flex items-center") do
          html.img(class: "attempt-subject-image h-8 w-8 mr-2 object-contain rounded-full")
          html.span(class: "attempt-subject-name font-medium text-sm")
        end
      end
      html.div(class: "attempt-answer-part p-3") do
        html.div(class: "flex items-center justify-between") do
          html.div(class: "flex items-center") do
            html.img(class: "attempt-answer-image h-8 w-8 mr-2 object-contain")
            html.span(class: "attempt-answer-name text-sm")
          end
          html.div(class: "attempt-result px-2 py-1 rounded-md text-xs font-medium")
        end
      end
      html.div(class: "text-xs p-2 bg-gray-50 text-gray-500 text-right attempt-time")
    end
  end
end
