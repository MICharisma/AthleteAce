content_for :title, @team ? "#{@team.name} · Game history" : "Game history"

output_buffer << Play::History.new(@history, @history_tab).render_in(self) do |history|
  history.heading @team
  history.filters
  history.weekly_accuracy

  if @team
    history.team_actions @team
  else
    history.insights do
      history.team_mixups
      history.player_mixups
      history.team_standings
    end
  end

  history.recent_attempts @game_attempts, @pagy
end
