# frozen_string_literal: true

class ShoutOutStream < ApplicationComponent
  include Phlex::Rails::Helpers::TurboFrameTag

  register_value_helper :current_ace

  def initialize(posts, feed_page: nil, next_path: nil, feed_path: nil)
    @posts, @feed_page, @next_path = posts, feed_page, next_path
    # Keep loaded pages through live refreshes, but never across different filters.
    @feed_key = ActiveSupport::Digest.hexdigest(feed_path) if feed_path
  end

  def view_template
    p(class: "round-caption") { "Newer posts and higher bids have a better chance of appearing first." }
    return if @posts.empty?
    return post_list unless @feed_page

    turbo_frame_tag page_id(@feed_page.page), class: "shout-out-posts-page", target: "_top" do
      post_list
      next_page if @feed_page.next
    end
  end

  private

  def post_list
    render ShoutOuts::PostList.new(@posts, viewer: current_ace)
  end

  def next_page
    frame = page_id(@feed_page.next)
    turbo_frame_tag frame, src: @next_path, loading: "lazy", class: "shout-out-posts-page feed-next-page-frame",
      target: "_top", data: { turbo_permanent: true } do
      div(class: "feed-next-page") do
        p(class: "round-caption") { "Loading more shout-outs…" }
        link_to "Load more", @next_path, class: "tool-button", rel: "next", data: { turbo_frame: frame }
      end
    end
  end

  def page_id(number)
    "shout-out-posts-page-#{number}-#{@feed_key}"
  end
end
