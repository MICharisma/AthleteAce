class ShoutOutStream < ApplicationComponent
  register_value_helper :current_ace

  def initialize(posts, feed_page: nil, next_path: nil)
    @posts, @feed_page, @next_path = posts, feed_page, next_path
  end

  def view_template
    p(class: "round-caption") { "Newer posts and higher bids have a better chance of appearing first." }
    return if @posts.empty?

    reactions = ShoutOutReactionSummary.new(posts: @posts, account: current_ace)
    if @feed_page
      render partial("feed/posts_page", posts: @posts, pagy: @feed_page, reactions: reactions, next_path: @next_path)
    else
      render partial({ partial: "shout_outs/card", collection: @posts, as: :post, locals: { reactions: reactions } })
    end
  end
end
