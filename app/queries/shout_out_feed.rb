class ShoutOutFeed
  HALF_LIFE = ShoutOuts::FeedRanking::HALF_LIFE
  PUBLISHED_AT_SQL = <<~SQL.squish.freeze
    COALESCE((
      SELECT MIN(moderation_decisions.created_at)
      FROM moderation_decisions
      WHERE moderation_decisions.subject_type = 'ShoutOut'
        AND moderation_decisions.subject_id = shout_outs.id
        AND moderation_decisions.action = 'approved'
    ), shout_outs.created_at)
  SQL

  def self.ranking
    ShoutOuts::FeedRanking.new(boosts: ShoutOutBoost.spent, published_at_sql: PUBLISHED_AT_SQL)
  end

  def self.ranked(scope, seed:)
    ranking.ranked(scope, seed: seed)
  end
end
