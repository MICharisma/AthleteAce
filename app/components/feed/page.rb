# frozen_string_literal: true

class Feed::Page < ApplicationComponent
  register_output_helper :browse_header

  def view_template
    yield self
  end

  def heading(title, &)
    browse_header title, eyebrow: "Feed", &
  end

  def back_to_feed
    link_to "Back to Feed", feed_path, class: "tool-button"
  end

  def post_card(post)
    render partial("shout_outs/card", post: post)
  end
end
