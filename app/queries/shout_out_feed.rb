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
class ShoutOutFeed
  HALF_LIFE = 2.days
  BASE_WEIGHT = 1

  # The tuning knob: feed weight bought by an amount, as SQL over a cents column.
  def self.dollar_weight_sql(cents)
    "SQRT(#{cents} / 100.0)"
  end

  def self.ranked(scope, seed:)
    quoted = ShoutOut.connection.quote(seed)
    draw = "(('x' || substr(md5(#{quoted} || ':' || shout_outs.id::text), 1, 13))::bit(52)::bigint + 0.5) / 4503599627370496.0"
    scope.order(Arel.sql("LN(-LN(#{draw})) - #{log_weight_sql} ASC"), id: :desc)
  end

  # ln(weight), summed in log space so an old post's fading terms can't underflow.
  def self.log_weight_sql
    published_at = <<~SQL.squish
      COALESCE((
        SELECT MIN(moderation_decisions.created_at)
        FROM moderation_decisions
        WHERE moderation_decisions.subject_type = 'ShoutOut'
          AND moderation_decisions.subject_id = shout_outs.id
          AND moderation_decisions.action = 'approved'
      ), shout_outs.created_at)
    SQL
    events = <<~SQL.squish
      SELECT (LN(#{BASE_WEIGHT} + #{dollar_weight_sql("shout_outs.bid_cents")}) - LN(2) * #{half_lives_since(published_at)})::float8 AS log_weight
      UNION ALL
      SELECT (LN(#{dollar_weight_sql("shout_out_boosts.amount_cents")}) - LN(2) * #{half_lives_since("shout_out_boosts.created_at")})::float8
      FROM shout_out_boosts
      WHERE shout_out_boosts.shout_out_id = shout_outs.id AND shout_out_boosts.status = 'spent'
    SQL
    <<~SQL.squish
      (SELECT peak + LN(SUM(EXP(GREATEST(log_weight - peak, -700))))
      FROM (SELECT log_weight, MAX(log_weight) OVER () AS peak FROM (#{events}) AS funding_events) AS weighted_events
      GROUP BY peak)
    SQL
  end

  def self.half_lives_since(timestamp)
    "(EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP AT TIME ZONE 'UTC' - #{timestamp})) / #{HALF_LIFE.to_i})"
  end
  private_class_method :half_lives_since
end
