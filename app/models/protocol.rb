class Protocol < ApplicationRecord
  scope :by_name, -> { order(:name, :entity_code) }

  has_many :figure_practice_relationships, dependent: :restrict_with_error

  validates :name, :entity_code, presence: true
  validates :entity_code, uniqueness: true

  after_update do
    if saved_change_to_name? || saved_change_to_description? || saved_change_to_routine?
      figure_practice_relationships.find_each { it.note_material_change! "#{entity_code} method changed" }
    end
  end
end
