class AddShoutOutTargets < ActiveRecord::Migration[8.1]
  def up
    create_table :shout_out_targets, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.references :shout_out, type: :uuid, foreign_key: { on_delete: :cascade }, index: false
      t.references :shout_out_draft, type: :uuid, foreign_key: { on_delete: :cascade }, index: false
      t.references :target, polymorphic: true, type: :uuid
      t.references :player, type: :uuid, foreign_key: { on_delete: :nullify }
      t.references :team, type: :uuid, foreign_key: { on_delete: :nullify }
      t.references :league, type: :uuid, foreign_key: { on_delete: :nullify }
      t.integer :position, null: false
      t.string :name
      t.index [:shout_out_id, :position], unique: true
      t.index [:shout_out_draft_id, :position], unique: true
      t.check_constraint "num_nonnulls(shout_out_id, shout_out_draft_id) = 1", name: "shout_out_targets_have_one_owner"
    end

    execute <<~SQL
      INSERT INTO shout_out_targets (shout_out_id, target_type, target_id, player_id, team_id, league_id, position, name)
      SELECT shout_outs.id, target_type, target_id, players.id, shout_outs.team_id, shout_outs.league_id, 0, target_name
      FROM shout_outs
      LEFT JOIN players ON target_type = 'Player' AND players.id = target_id
    SQL
    execute <<~SQL
      INSERT INTO shout_out_targets (shout_out_draft_id, target_type, target_id, position)
      SELECT id, target_type, target_id, 0 FROM shout_out_drafts WHERE target_id IS NOT NULL
    SQL

    remove_check_constraint :shout_out_drafts, name: "drafts_supported_target"
    remove_reference :shout_out_drafts, :target, polymorphic: true, index: { name: "index_shout_out_drafts_on_target" }
    remove_reference :shout_outs, :target, polymorphic: true, index: { name: "index_shout_outs_on_target" }
    remove_reference :shout_outs, :team, foreign_key: true
    remove_reference :shout_outs, :league, foreign_key: true
  end

  def down
    raise ActiveRecord::IrreversibleMigration, "A shout-out can now have more than one target"
  end
end
