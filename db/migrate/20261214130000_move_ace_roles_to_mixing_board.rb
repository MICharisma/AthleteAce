class MoveAceRolesToMixingBoard < ActiveRecord::Migration[8.1]
  def up
    create_table :moderation_role_assignments, id: :uuid do |t|
      t.string :actor_type, null: false
      t.uuid :actor_id, null: false
      t.string :domain, null: false
      t.string :role, null: false
      t.string :assigned_by_type
      t.uuid :assigned_by_id
      t.text :reason
      t.string :revoked_by_type
      t.uuid :revoked_by_id
      t.datetime :revoked_at
      t.timestamps

      t.index [ :actor_type, :actor_id, :domain ], unique: true, where: "revoked_at IS NULL",
        name: "idx_moderation_role_assignments_one_active_per_domain"
      t.index [ :domain, :role ], where: "revoked_at IS NULL", name: "idx_moderation_role_assignments_active_roles"
    end

    execute <<~SQL
      INSERT INTO moderation_role_assignments (id, actor_type, actor_id, domain, role, reason, created_at, updated_at)
      SELECT gen_random_uuid(), 'Ace', id, 'athlete_ace', CASE WHEN admin THEN 'admin' ELSE 'moderator' END,
        'Moved from the aces admin and moderator columns', NOW(), NOW()
      FROM aces WHERE admin OR moderator
    SQL

    remove_column :aces, :admin
    remove_column :aces, :moderator
  end

  def down
    add_column :aces, :admin, :boolean, default: false, null: false
    add_column :aces, :moderator, :boolean, default: false, null: false
    execute <<~SQL
      UPDATE aces SET admin = (assignments.role = 'admin'), moderator = (assignments.role = 'moderator')
      FROM moderation_role_assignments assignments
      WHERE assignments.actor_type = 'Ace' AND assignments.actor_id = aces.id
        AND assignments.domain = 'athlete_ace' AND assignments.revoked_at IS NULL
    SQL
    drop_table :moderation_role_assignments
  end
end
