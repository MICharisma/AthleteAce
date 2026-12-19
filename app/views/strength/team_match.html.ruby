output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @division.present? ? "#{@division.name} Division Quiz - Team Match" : "Team Match - Strength Training"
  concat render "shared/game_frame",
    game_type: "team_match",
    subject: @current_player,
    correct_answer: @correct_team,
    choices: @team_choices,
    content_partial: "strength/team_match_content"
end
