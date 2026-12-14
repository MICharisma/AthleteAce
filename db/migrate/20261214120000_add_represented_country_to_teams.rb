class AddRepresentedCountryToTeams < ActiveRecord::Migration[8.1]
  def change
    add_reference :teams, :represented_country, type: :uuid, foreign_key: { to_table: :countries }, comment: "The country a national team represents; blank for clubs"
  end
end
