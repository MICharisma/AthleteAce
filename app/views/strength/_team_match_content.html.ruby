output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(unified_game_container "team_match" do
    html.div(class: "flex flex-col lg:flex-row gap-8") do
      html.div(class: "lg:w-1/3") { game_subject_card(subject, "team_match") }
      html.div(class: "lg:w-2/3") do
        html.div(class: "team-match-container") do
          concat game_choices_grid(choices, correct_answer, "team_match")
          concat game_progress_display
        end
      end
    end
  end)
  concat game_correct_answer_overlay("team_match")
end
