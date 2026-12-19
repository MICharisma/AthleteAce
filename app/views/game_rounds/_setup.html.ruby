output_buffer << GameRounds::Setup.new(@setup).render_in(self) do |round|
  round.errors
  round.settings do |form|
    round.choose_game form
    round.question_topic form if @setup.game_type == "multiple_choice"
    round.render GameRounds::Scope.new(@setup, form, @sports)
    round.choose_pace form
  end
  round.start_controls
end
