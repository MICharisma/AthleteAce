class ShoutOutFeed
  HALF_LIFE = ShoutOuts::FeedRanking::HALF_LIFE
  PUBLISHED_AT_SQL = "COALESCE(shout_outs.published_at, shout_outs.created_at)".freeze

  def self.ranking
    ShoutOuts::FeedRanking.new(boosts: ShoutOutBoost.spent, published_at_sql: PUBLISHED_AT_SQL)
  end

  def self.ranked(scope, seed:)
    ranking.ranked(scope, seed: seed)
  end
end
