# frozen_string_literal: true

class CreatePaymentReceipts < ActiveRecord::Migration[8.1]
  def change
    create_table :payment_receipts, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :receipt_number, null: false
      t.bigint :sequence_number, null: false
      t.references :ace, type: :uuid, null: false, foreign_key: true
      t.references :stripe_purchase, type: :uuid, null: false, foreign_key: true, index: { unique: true }
      t.integer :amount_cents, null: false
      t.string :currency, null: false, default: "usd"
      t.datetime :issued_at, null: false
      t.jsonb :snapshot, null: false, default: {}

      t.timestamps
    end

    add_index :payment_receipts, :receipt_number, unique: true
    add_index :payment_receipts, :sequence_number, unique: true
  end
end
