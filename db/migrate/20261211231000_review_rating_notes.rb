class ReviewRatingNotes < ActiveRecord::Migration[8.1]
  def change
    add_column :ratings, :moderation_status, :string, default: "pending", null: false
    add_column :ratings, :moderation_revision, :integer, default: 1, null: false
  end
end
