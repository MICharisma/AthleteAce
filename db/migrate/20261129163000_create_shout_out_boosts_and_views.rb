class CreateShoutOutBoostsAndViews < ActiveRecord::Migration[8.1]
  def change
    create_table :shout_out_boosts, id: :uuid do |t|
      t.references :shout_out, type: :uuid, null: false, foreign_key: true
      t.references :ace, type: :uuid, null: false, foreign_key: true
      t.bigint :amount_cents, null: false
      t.string :status, null: false, default: "spent"
      t.string :request_key, null: false
      t.timestamps
      t.index [ :shout_out_id, :request_key ], unique: true
      t.check_constraint "amount_cents > 0 AND status IN ('spent', 'refunded')", name: "shout_out_boost_amount_and_status"
    end

    create_table :shout_out_views, id: :uuid do |t|
      t.references :shout_out, type: :uuid, null: false, foreign_key: true, index: false
      t.string :visitor_token, null: false
      t.date :viewed_on, null: false
      t.datetime :created_at, null: false
      t.index [ :shout_out_id, :visitor_token, :viewed_on ], unique: true, name: "index_shout_out_views_once_per_visitor_per_day"
      t.index [ :shout_out_id, :created_at ]
    end

    add_column :shout_outs, :views_count, :integer, null: false, default: 0
  end
end
