class MainCharacterSync < ApplicationRecord
  STATES = %w[pending synced review merge_needed failed skipped].freeze

  belongs_to :figure

  validates :state, inclusion: { in: STATES }
  validates :figure_id, uniqueness: true
end
