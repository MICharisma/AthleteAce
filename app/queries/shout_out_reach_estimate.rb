class ShoutOutReachEstimate
  def initialize(feed_path:, author_id:, post_id:)
    @feed_path = feed_path
    @author_id = author_id
    @post_id = post_id
  end

  def inputs
    estimate = ShoutOuts::ReachEstimate.new(posts: ShoutOut.live, ranking: ShoutOutFeed.ranking,
      slots: Pagy::OPTIONS.fetch(:limit), post_id: @post_id)
    estimate.inputs visitor_days: recent_visitor_days
  end

  private

  def recent_visitor_days
    end_of_window = Time.current.beginning_of_day
    start_of_window = end_of_window - ShoutOuts::ReachEstimate::TRAFFIC_WINDOW
    Ahoy::Event.joins(:visit)
      .where(name: "page_viewed", time: start_of_window...end_of_window)
      .where("ahoy_events.properties @> ?", { path: @feed_path }.to_json)
      .where("COALESCE(ahoy_events.user_id, ahoy_visits.user_id) IS DISTINCT FROM ?", @author_id)
      .where.not(ahoy_visits: { visitor_token: nil })
      .distinct.count(Arel.sql("(ahoy_visits.visitor_token, ahoy_events.time::date)"))
  end
end
