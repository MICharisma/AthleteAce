class MainCharacterFeedCursor < ApplicationRecord
  validates :purpose, inclusion: { in: MainCharacterName::PURPOSES }, uniqueness: true
end
