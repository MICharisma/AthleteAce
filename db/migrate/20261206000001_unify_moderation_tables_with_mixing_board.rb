# frozen_string_literal: true

class UnifyModerationTablesWithMixingBoard < ActiveRecord::Migration[8.1]
  ACTION_MAP = {
    "submitted" => "submit",
    "approved" => "approve",
    "rejected" => "reject",
    "hidden" => "hide",
    "reopened" => "reopen"
  }.freeze

  def up
    execute <<~SQL.squish
      UPDATE moderation_decisions
      SET internal_reason = COALESCE(internal_reason, reason),
          actor_type = CASE
            WHEN actor_id IS NOT NULL AND actor_type IS NULL THEN 'Ace'
            ELSE actor_type
          END
    SQL

    ACTION_MAP.each do |legacy, canonical|
      execute "UPDATE moderation_decisions SET action = '#{canonical}' WHERE action = '#{legacy}'"
    end

    remove_column :moderation_decisions, :reason, :text if column_exists?(:moderation_decisions, :reason)

    unless foreign_key_exists?(:moderation_decisions, :moderation_decisions, column: :supersedes_decision_id)
      add_foreign_key :moderation_decisions, :moderation_decisions, column: :supersedes_decision_id, on_delete: :nullify
    end

    execute <<~SQL.squish
      UPDATE moderation_escalations
      SET subject_label = COALESCE(subject_label, subject_name),
          subject_owner_type = CASE
            WHEN subject_ace_id IS NOT NULL AND subject_owner_id IS NULL THEN 'Ace'
            ELSE subject_owner_type
          END,
          subject_owner_id = COALESCE(subject_owner_id, subject_ace_id),
          requested_by_type = CASE
            WHEN requested_by_id IS NOT NULL AND requested_by_type IS NULL THEN 'Ace'
            ELSE requested_by_type
          END,
          resolved_by_type = CASE
            WHEN resolved_by_id IS NOT NULL AND resolved_by_type IS NULL THEN 'Ace'
            ELSE resolved_by_type
          END,
          revision = COALESCE(revision, 1),
          captured_status = COALESCE(captured_status, 'pending')
    SQL

    change_column_null :moderation_escalations, :revision, false
    change_column_null :moderation_escalations, :captured_status, false

    remove_foreign_key :moderation_escalations, :aces, column: :subject_ace_id, if_exists: true
    remove_index :moderation_escalations, name: :index_moderation_escalations_on_subject_ace_id, if_exists: true
    remove_column :moderation_escalations, :subject_name, :string if column_exists?(:moderation_escalations, :subject_name)
    remove_column :moderation_escalations, :subject_ace_id, :uuid if column_exists?(:moderation_escalations, :subject_ace_id)

    unless index_exists?(:moderation_escalations, %i[requested_by_type requested_by_id request_key], name: "idx_moderation_escalations_request_key")
      add_index :moderation_escalations, %i[requested_by_type requested_by_id request_key],
        unique: true,
        name: "idx_moderation_escalations_request_key"
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
