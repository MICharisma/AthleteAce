class Players::ShoutOutsController < ApplicationController
  def index
    @player = Player.find(params.expect(:player_id))
    seed = session[:shout_out_feed_seed] ||= SecureRandom.hex(16)
    posts = ShoutOutFeed.ranked(ShoutOut.live.placed_in(player_id: @player.id), seed: seed).includes(:created_by, target_links: [:target, :team])
    @pagy, @posts = pagy(posts, limit: 25)
    record_shout_out_views @posts
    response.headers["Cache-Control"] = "private, no-store"
  end
end
