class AddLabeledNamesToFigures < ActiveRecord::Migration[8.1]
  def change
    add_column :figures, :labeled_names, :jsonb, default: [], null: false
    add_column :main_character_names, :names, :jsonb, default: [], null: false
  end
end
