# frozen_string_literal: true

class CreateBackupRuns < ActiveRecord::Migration[8.1]
  def change
    create_table :backup_runs, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :status, null: false, default: "running"
      t.string :trigger, null: false, default: "scheduled"
      t.string :database_name, null: false
      t.string :bucket
      t.string :object_key
      t.bigint :byte_size
      t.string :checksum_sha256
      t.integer :pruned_count, null: false, default: 0
      t.integer :retained_count
      t.datetime :started_at, null: false
      t.datetime :finished_at
      t.text :error_message

      t.timestamps
    end

    add_index :backup_runs, :started_at
    add_index :backup_runs, %i[status started_at]
  end
end
