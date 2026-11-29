class ShoutOutReachEstimate
  TRAFFIC_WINDOW = 28.days
  ESTIMATE_WINDOW = 7.days
  MINIMUM_VISITOR_DAYS = 20
  SAMPLE_SIZE = 128

  def initialize(feed_path:, author_id:, post_id:)
    @feed_path = feed_path
    @author_id = author_id
    @post_id = post_id
  end

  def inputs
    visitor_days = recent_visitor_days
    return if visitor_days < MINIMUM_VISITOR_DAYS

    weights = ShoutOut.live.order(:id).pluck(:id, Arel.sql(ShoutOutFeed.log_weight_sql)).to_h
    weights.transform_values! { |log_weight| Math.exp([ log_weight, -700 ].max) }
    current_weight = @post_id ? weights.delete(@post_id) : 0
    return unless current_weight

    {
      audience: visitor_days * ESTIMATE_WINDOW.to_f / TRAFFIC_WINDOW.to_f,
      current_weight: current_weight,
      base_weight: @post_id ? 0 : ShoutOutFeed::BASE_WEIGHT,
      thresholds: page_thresholds(weights.values)
    }
  end

  private

  def recent_visitor_days
    end_of_window = Time.current.beginning_of_day
    Ahoy::Event.joins(:visit)
      .where(name: "page_viewed", time: (end_of_window - TRAFFIC_WINDOW)...end_of_window)
      .where("ahoy_events.properties @> ?", { path: @feed_path }.to_json)
      .where("COALESCE(ahoy_events.user_id, ahoy_visits.user_id) IS DISTINCT FROM ?", @author_id)
      .where.not(ahoy_visits: { visitor_token: nil })
      .distinct.count(Arel.sql("(ahoy_visits.visitor_token, ahoy_events.time::date)"))
  end

  # Each threshold is the last first-page slot in a simulated draw of the other posts.
  def page_thresholds(weights)
    slots = Pagy::OPTIONS.fetch(:limit)
    return [] if weights.size < slots

    random = Random.new(0)
    Array.new(SAMPLE_SIZE) do
      weights.map { |weight| -Math.log(1 - random.rand) / weight }.min(slots).last
    end
  end
end
