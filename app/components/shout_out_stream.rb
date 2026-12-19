class ShoutOutStream < ApplicationComponent
  register_value_helper :current_ace

  def initialize(posts, feed_page: nil, next_path: nil)
    @posts, @feed_page, @next_path = posts, feed_page, next_path
  end

  def view_template
    ranking_note
    return if @posts.empty?

    post_list = ShoutOuts::PostList.new(@posts, viewer: current_ace)
    return render post_list unless @feed_page

    render partial("feed/posts_page", post_list: post_list, pagy: @feed_page, next_path: @next_path)
  end

  private

  def ranking_note
    p(class: "round-caption") { "Newer posts and higher bids have a better chance of appearing first." }
  end
end
