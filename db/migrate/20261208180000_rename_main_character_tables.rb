class RenameMainCharacterTables < ActiveRecord::Migration[8.1]
  def change
    rename_table :rizz_feed_cursors, :main_character_feed_cursors
    rename_table :rizz_names, :main_character_names
    rename_table :rizz_syncs, :main_character_syncs

    rename_column :main_character_names, :rizz_entity_id, :main_character_entity_id
    rename_column :main_character_names, :rizz_code, :main_character_code
    rename_column :main_character_syncs, :rizz_entity_id, :main_character_entity_id
    rename_column :main_character_syncs, :rizz_code, :main_character_code
    rename_column :main_character_syncs, :rizz_version, :main_character_version

    reversible do |direction|
      direction.up do
        execute "ALTER TABLE main_character_names RENAME CONSTRAINT rizz_names_state TO main_character_names_state"
        execute "ALTER TABLE main_character_syncs RENAME CONSTRAINT rizz_syncs_state TO main_character_syncs_state"
      end
      direction.down do
        execute "ALTER TABLE main_character_names RENAME CONSTRAINT main_character_names_state TO rizz_names_state"
        execute "ALTER TABLE main_character_syncs RENAME CONSTRAINT main_character_syncs_state TO rizz_syncs_state"
      end
    end
  end
end
