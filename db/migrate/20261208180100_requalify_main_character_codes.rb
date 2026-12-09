class RequalifyMainCharacterCodes < ActiveRecord::Migration[8.1]
  ENTITY_TABLES = %w[figures countries states cities].freeze

  def up
    ENTITY_TABLES.each do |table|
      execute <<~SQL
        UPDATE #{table}
        SET entity_code = regexp_replace(entity_code, '^MIC-RZZ-', 'MIC-MAIN-')
        WHERE entity_code LIKE 'MIC-RZZ-%'
      SQL
    end

    execute <<~SQL
      UPDATE entity_codes
      SET catalog = 'MAIN'
      WHERE namespace = 'MIC' AND catalog = 'RZZ'
    SQL
    execute <<~SQL
      UPDATE entity_codes
      SET canonical_code = regexp_replace(canonical_code, '^MIC-RZZ-', 'MIC-MAIN-')
      WHERE canonical_code LIKE 'MIC-RZZ-%'
    SQL
    execute <<~SQL
      UPDATE entity_codes
      SET code = regexp_replace(code, '^MIC-RZZ-', 'MIC-MAIN-')
      WHERE code LIKE 'MIC-RZZ-%'
    SQL

    %w[main_character_names main_character_syncs].each do |table|
      execute <<~SQL
        UPDATE #{table}
        SET main_character_code = regexp_replace(main_character_code, '^MIC-RZZ-', 'MIC-MAIN-')
        WHERE main_character_code LIKE 'MIC-RZZ-%'
      SQL
    end
  end

  def down
    ENTITY_TABLES.each do |table|
      execute <<~SQL
        UPDATE #{table}
        SET entity_code = regexp_replace(entity_code, '^MIC-MAIN-', 'MIC-RZZ-')
        WHERE entity_code LIKE 'MIC-MAIN-%'
      SQL
    end

    execute <<~SQL
      UPDATE entity_codes
      SET catalog = 'RZZ'
      WHERE namespace = 'MIC' AND catalog = 'MAIN'
    SQL
    execute <<~SQL
      UPDATE entity_codes
      SET canonical_code = regexp_replace(canonical_code, '^MIC-MAIN-', 'MIC-RZZ-')
      WHERE canonical_code LIKE 'MIC-MAIN-%'
    SQL
    execute <<~SQL
      UPDATE entity_codes
      SET code = regexp_replace(code, '^MIC-MAIN-', 'MIC-RZZ-')
      WHERE code LIKE 'MIC-MAIN-%'
    SQL

    %w[main_character_names main_character_syncs].each do |table|
      execute <<~SQL
        UPDATE #{table}
        SET main_character_code = regexp_replace(main_character_code, '^MIC-MAIN-', 'MIC-RZZ-')
        WHERE main_character_code LIKE 'MIC-MAIN-%'
      SQL
    end
  end
end
