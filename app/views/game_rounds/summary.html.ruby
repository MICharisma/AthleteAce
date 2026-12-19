content_for :title, "Round complete"

output_buffer << GameRounds::Summary.new(@round, @stats).render_in(self) do |results|
  results.heading
  results.scorecard
  if @learning_entries.any?
    concat render partial: "learning_progress", collection: @learning_entries, as: :entry
  elsif @group_overview
    results.group_progress @group_overview
  end
  results.next_steps group_missing: @round.scope["player_group_id"] && !@summary_group
  results.review @results
end
