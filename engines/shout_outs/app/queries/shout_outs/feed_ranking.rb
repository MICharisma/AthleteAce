# Orders live shout-outs by a weighted random draw, stable within a visitor's session.
#
# A post's weight is the sum over its funding events of
#
#   event_weight * 0.5 ** (age_of_event / HALF_LIFE)
#
# where the events are the bid, dated when the post was first approved, and each
# spent boost, dated when it was bought. The bid's event_weight is
# BASE_WEIGHT + dollar_weight(bid); a boost's is dollar_weight(amount). Every term
# fades at the same rate, so time alone never reorders posts; only new money does.
# Each visitor's seed draws a key of -ln(u) / weight per post, so the chance a
# post sorts above another is proportional to its weight.
class ShoutOuts::FeedRanking
  HALF_LIFE = 2.days
  BASE_WEIGHT = 1

  def initialize(boosts:, published_at_sql:)
    @boosts = boosts
    @published_at_sql = published_at_sql
  end

  def ranked(scope, seed:)
    scope.model.with_connection do |connection|
      posts = connection.quote_table_name(scope.table_name)
      quoted_seed = connection.quote(seed)
      draw = "(('x' || substr(md5(#{quoted_seed} || ':' || #{posts}.id::text), 1, 13))::bit(52)::bigint + 0.5) / 4503599627370496.0"
      scope.order(Arel.sql("LN(-LN(#{draw})) - #{log_weight_sql(scope)} ASC"), id: :desc)
    end
  end

  # ln(weight), summed in log space so an old post's fading terms can't underflow.
  def log_weight_sql(scope)
    posts, boosts = scope.model.with_connection do |connection|
      [ connection.quote_table_name(scope.table_name), connection.quote_table_name(@boosts.table_name) ]
    end
    boost_weight = "(LN(#{dollar_weight_sql("#{boosts}.amount_cents")}) - LN(2) * #{half_lives_since("#{boosts}.created_at")})::float8"
    boost_events = @boosts.where("#{boosts}.shout_out_id = #{posts}.id").reselect(Arel.sql(boost_weight)).to_sql
    events = <<~SQL.squish
      SELECT (LN(#{BASE_WEIGHT} + #{dollar_weight_sql("#{posts}.bid_cents")}) - LN(2) * #{half_lives_since(@published_at_sql)})::float8 AS log_weight
      UNION ALL
      #{boost_events}
    SQL
    <<~SQL.squish
      (SELECT peak + LN(SUM(EXP(GREATEST(log_weight - peak, -700))))
      FROM (SELECT log_weight, MAX(log_weight) OVER () AS peak FROM (#{events}) AS funding_events) AS weighted_events
      GROUP BY peak)
    SQL
  end

  private

  def dollar_weight_sql(cents)
    "SQRT(#{cents} / 100.0)"
  end

  def half_lives_since(timestamp)
    "(EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP AT TIME ZONE 'UTC' - #{timestamp})) / #{HALF_LIFE.to_i})"
  end
end
