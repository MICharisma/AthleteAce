class AttributeWireStatements < ActiveRecord::Migration[8.1]
  def change
    change_table :attributed_statements do |t|
      t.references :wire_ace, type: :uuid, foreign_key: { to_table: :aces }
      t.string :wire_id, :wire_grant_id, :wire_label, :wire_request_id, :wire_payload_digest
      t.index [ :wire_ace_id, :wire_id, :wire_request_id ], unique: true, where: "wire_id IS NOT NULL",
        name: "unique_statement_wire_request"
    end
  end
end
