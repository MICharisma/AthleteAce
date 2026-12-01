class RemovePlacementColumnsFromShoutOutTargets < ActiveRecord::Migration[8.1]
  def change
    remove_reference :shout_out_targets, :player, type: :uuid, foreign_key: { on_delete: :nullify }
    remove_reference :shout_out_targets, :team, type: :uuid, foreign_key: { on_delete: :nullify }
    remove_reference :shout_out_targets, :league, type: :uuid, foreign_key: { on_delete: :nullify }
  end
end
