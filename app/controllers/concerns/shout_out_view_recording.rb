module ShoutOutViewRecording
  private

  # Count posts a visitor was actually served. Turbo's hover prefetch is not a
  # view, and Ahoy's exclusions (bots, staff, opted-out browsers) apply here too.
  def record_shout_out_views(posts)
    return if request.headers["X-Sec-Purpose"] == "prefetch" || ahoy.exclude?

    ShoutOutView.record! posts, visitor_token: ahoy.visitor_token, viewer: current_ace
  end
end
