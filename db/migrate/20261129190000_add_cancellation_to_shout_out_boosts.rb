class AddCancellationToShoutOutBoosts < ActiveRecord::Migration[8.1]
  def change
    add_column :shout_out_boosts, :returned_cents, :bigint, null: false, default: 0
    add_column :shout_out_boosts, :cancelled_at, :datetime
    reversible { |direction| direction.up { execute "UPDATE shout_out_boosts SET returned_cents = amount_cents WHERE status = 'refunded'" } }

    remove_check_constraint :shout_out_boosts, "amount_cents > 0 AND status IN ('spent', 'refunded')", name: "shout_out_boost_amount_and_status"
    add_check_constraint :shout_out_boosts, "amount_cents > 0 AND status IN ('spent', 'refunded', 'cancelled')", name: "shout_out_boost_amount_and_status"
    add_check_constraint :shout_out_boosts, "returned_cents >= 0 AND returned_cents <= amount_cents", name: "shout_out_boost_returned_within_amount"
  end
end
