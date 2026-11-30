class FeedPostsController < ApplicationController
  def show
    @post = ShoutOut.live.includes(:created_by, target_links: [:target, :team]).find(params[:id])
    record_shout_out_views [ @post ]
    response.headers["Cache-Control"] = "private, no-store"
  end
end
