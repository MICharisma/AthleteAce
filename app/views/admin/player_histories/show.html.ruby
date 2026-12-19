content_for :title, "#{@player.name} · Player history"

output_buffer << Admin::PlayerHistory.new(@player, tab: @tab).render_in(self) do |history|
  history.player_links
  history.profile
  history.tabs @counts
  history.records @records, @pagy
end
