content_for :title, GameRound::GAMES.fetch(@round.game_type)

output_buffer << GameRounds::Question.new(@round, @stats).render_in(self) do |game|
  game.alert flash[:alert] if turbo_frame_request? && flash[:alert]
  game.replay_notice if @round.repeats_subjects?
  game.scoreboard

  if @round.paused?
    game.pause_screen
  else
    game.prompt @subject
    game.choices @attempt
    game.feedback @attempt, @miss_count if @attempt
    game.controls
  end
end
