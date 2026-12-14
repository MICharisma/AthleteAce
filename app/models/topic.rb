class Topic < ApplicationRecord
  scope :by_name, -> { order(:name, :entity_code) }

  has_many :attributed_statements, dependent: :restrict_with_error

  validates :name, :entity_code, presence: true
  validates :name, :entity_code, uniqueness: true
end
