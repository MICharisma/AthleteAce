class Position < ApplicationRecord
  KINDS = %w[position apparatus event weapon].freeze

  belongs_to :sport
  belongs_to :parent, class_name: "Position", optional: true
  has_many :children, class_name: "Position", foreign_key: :parent_id, inverse_of: :parent, dependent: :nullify
  has_many :position_assignments, dependent: :destroy

  validates :name, presence: true
  validates :name, uniqueness: { scope: :sport_id, message: "already exists for this sport" }
  validates :kind, inclusion: { in: KINDS }
  validate :parent_in_same_sport

  # The order a line-up reads in, offense before defense.
  LINEUP_ORDER = %w[QB RB FB WR TE OL OT G PG SG F SF PF C DE DT LB DB CB S PK P LS].freeze

  def to_s
    name
  end

  # The broadest position this one belongs to, such as Offense for a quarterback.
  def group
    parent ? parent.group : self
  end

  def lineup_order
    LINEUP_ORDER.index(abbreviation) || LINEUP_ORDER.size
  end

  def self.ransackable_attributes(auth_object = nil)
    [ "abbreviation", "created_at", "description", "id", "kind", "name", "parent_id", "sport_id", "updated_at" ]
  end

  def self.ransackable_associations(auth_object = nil)
    [ "children", "parent", "position_assignments", "sport" ]
  end

  private

  def parent_in_same_sport
    return unless parent
    errors.add :parent, "must belong to the same sport" unless parent.sport_id == sport_id
    ancestor = parent
    seen = []
    while ancestor
      if (id && ancestor.id == id) || seen.include?(ancestor.id)
        errors.add :parent, "cannot loop back to the position"
        break
      end
      seen << ancestor.id
      ancestor = ancestor.parent
    end
  end
end
