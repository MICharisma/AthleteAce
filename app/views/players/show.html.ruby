content_for :title, player_display_name(@player)

output_buffer << PlayerProfile.new(@player).render_in(self) do |profile|
  profile.breadcrumbs @filtered_breadcrumb, @current_filters
  profile.identity
  profile.memory @memory_stats
  profile.ratings
  profile.shout_outs @shout_outs, @weekly_shout_out_count
  profile.names @other_names if @other_names.any?
  profile.related
  profile.seasons @seasons if @seasons.any?
  profile.games @games_count if @games_count.positive?
  profile.contact
end
