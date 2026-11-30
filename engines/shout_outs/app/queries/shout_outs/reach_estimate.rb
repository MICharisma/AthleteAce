class ShoutOuts::ReachEstimate
  TRAFFIC_WINDOW = 28.days
  ESTIMATE_WINDOW = 7.days
  MINIMUM_VISITOR_DAYS = 20
  SAMPLE_SIZE = 128

  def initialize(posts:, ranking:, slots:, post_id:)
    @posts = posts
    @ranking = ranking
    @slots = slots
    @post_id = post_id
  end

  def inputs(visitor_days:)
    return if visitor_days < MINIMUM_VISITOR_DAYS

    weights = @posts.order(:id).pluck(:id, Arel.sql(@ranking.log_weight_sql(@posts))).to_h
    weights.transform_values! { |log_weight| Math.exp([ log_weight, -700 ].max) }
    current_weight = @post_id ? weights.delete(@post_id) : 0
    return unless current_weight

    {
      audience: visitor_days * ESTIMATE_WINDOW.to_f / TRAFFIC_WINDOW.to_f,
      current_weight: current_weight,
      base_weight: @post_id ? 0 : ShoutOuts::FeedRanking::BASE_WEIGHT,
      thresholds: page_thresholds(weights.values)
    }
  end

  private

  # Each threshold is the last first-page slot in a simulated draw of the other posts.
  def page_thresholds(weights)
    return [] if weights.size < @slots

    random = Random.new(0)
    Array.new(SAMPLE_SIZE) do
      weights.map { |weight| -Math.log(1 - random.rand) / weight }.min(@slots).last
    end
  end
end
