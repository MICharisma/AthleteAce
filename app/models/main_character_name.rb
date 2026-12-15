class MainCharacterName < ApplicationRecord
  PURPOSES = %w[referring short].freeze

  belongs_to :figure

  validates :purpose, inclusion: { in: PURPOSES }
  validates :state, inclusion: { in: %w[current invalidated] }

  def label
    display_name if state == "current"
  end
end
