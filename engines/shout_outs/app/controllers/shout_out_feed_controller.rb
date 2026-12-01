class ShoutOutFeedController < ShoutOuts::BaseController
  before_action :private_shout_out_response

  def index
    @query = params[:q].to_s.strip.first(80)
    posts = ShoutOut.live
    posts = posts.matching_text(@query) if @query.present?
    seed = session[:shout_out_feed_seed] ||= SecureRandom.hex(16)
    @pagy, @posts = pagy(ShoutOutFeed.ranked(posts.for_cards, seed: seed))
    record_shout_out_views @posts
  end
end
