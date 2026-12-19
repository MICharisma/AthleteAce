content_for :title, @view == "my_teams" ? t(".my_teams") : t(".title")
turbo_refreshes_with method: :morph, scroll: :preserve
concat turbo_stream_from "public_shout_outs"

output_buffer << Feed::Index.new(@view, @query, @sport, @league).render_in(self) do |feed|
  feed.tabs
  feed.layout do
    feed.primary do
      feed.search @sports, @leagues
      feed.active_filters
      feed.my_teams @teams, @pagy, @followed_ids, @affinity_ids if @view == "my_teams"
      feed.posts @posts, @posts_pagy if @posts
      feed.play_preview unless current_ace
    end
    feed.writing_tools
  end
end
