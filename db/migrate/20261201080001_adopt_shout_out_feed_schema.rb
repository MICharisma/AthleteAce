class AdoptShoutOutFeedSchema < ActiveRecord::Migration[8.1]
  def up
    rename_column :shout_out_drafts, :ace_id, :author_id
    rename_column :shout_out_boosts, :ace_id, :booster_id
    rename_column :shout_out_reactions, :ace_id, :reactor_id
    add_column :shout_outs, :published_at, :datetime
    remove_check_constraint :shout_outs, name: "shout_out_funding_states"
    add_check_constraint :shout_outs, "funding_status IN ('unfunded', 'reserved', 'spent', 'refunded')", name: "shout_out_funding_states"

    execute <<~SQL
      UPDATE shout_outs
      SET published_at = COALESCE(approvals.approved_at, shout_outs.created_at)
      FROM (
        SELECT shout_outs.id, MIN(moderation_decisions.created_at) AS approved_at
        FROM shout_outs
        LEFT JOIN moderation_decisions ON moderation_decisions.subject_type = 'ShoutOut'
          AND moderation_decisions.subject_id = shout_outs.id AND moderation_decisions.action = 'approved'
        GROUP BY shout_outs.id
      ) approvals
      WHERE approvals.id = shout_outs.id
        AND (approvals.approved_at IS NOT NULL OR shout_outs.moderation_status = 'approved')
    SQL
  end

  def down
    remove_check_constraint :shout_outs, name: "shout_out_funding_states"
    add_check_constraint :shout_outs,
      "payment_method IN ('credit', 'stripe') AND funding_status IN ('unfunded', 'reserved', 'spent', 'refunded')",
      name: "shout_out_funding_states"
    remove_column :shout_outs, :published_at
    rename_column :shout_out_reactions, :reactor_id, :ace_id
    rename_column :shout_out_boosts, :booster_id, :ace_id
    rename_column :shout_out_drafts, :author_id, :ace_id
  end
end
