content_for :title, "Admin overview"

output_buffer << Admin::Dashboard.new(@overview).render_in(self) do |dashboard|
  dashboard.heading
  dashboard.today
  dashboard.totals aces: @ace_count, players: @player_count, teams: @team_count, pending: shell_pending_count
  dashboard.shortcuts

  dashboard.cash_purchases
  dashboard.review_events
  dashboard.moderation_health
  dashboard.database_backups
  dashboard.open_escalations
end
