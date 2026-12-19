output_buffer << Phlex::HTML.render_in(self) do |html|
  estimate = ShoutOutReachEstimate.new(feed_path: feed_path, author_id: post ? post.created_by_id : current_ace.id, post_id: post&.id)
  concat render "shout_outs/reach_estimate", estimate: estimate.inputs, kind: post ? :boost : :bid
end
