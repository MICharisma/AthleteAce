class SeparateRollCallAnswersAndReviewContexts < ActiveRecord::Migration[8.1]
  def change
    add_column :game_attempts, :answer_key, :string
    add_column :game_attempts, :practice_key, :string
    add_column :practice_reviews, :context_key, :string, null: false, default: ""
    keys = %i[ace_id game_type subject_type subject_id target_type target_id]
    remove_index :practice_reviews, keys, unique: true, name: :index_practice_reviews_on_identity
    add_index :practice_reviews, keys + [:context_key], unique: true, name: :index_practice_reviews_on_identity
  end
end
