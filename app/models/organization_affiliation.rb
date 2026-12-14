class OrganizationAffiliation < ApplicationRecord
  include DateRanged

  belongs_to :organization
  belongs_to :team

  has_one :league, through: :team
  has_one :sport, through: :league

  validates :organization, presence: true
  validates :team, presence: true
  validates :team_id, uniqueness: { scope: [:organization_id, :start_date], message: "already has this organization affiliation starting on this date" }
  validates :end_date, comparison: { greater_than_or_equal_to: :start_date }, if: -> { start_date.present? && end_date.present? }
  validate :team_affiliations_do_not_overlap

  scope :newest_first, -> { order(start_date: :desc, end_date: :desc, created_at: :desc) }

  def self.ransackable_attributes(auth_object = nil)
    column_names
  end

  def self.ransackable_associations(auth_object = nil)
    reflect_on_all_associations.map { |association| association.name.to_s }
  end

  def active_on?(date)
    starts_before = start_date.blank? || start_date <= date
    ends_after = end_date.blank? || end_date >= date

    starts_before && ends_after
  end

  private

  def team_affiliations_do_not_overlap
    return unless team

    overlapping_affiliation = team.organization_affiliations.where.not(id: id).overlapping(start_date, end_date).first

    return unless overlapping_affiliation

    errors.add(
      :base,
      "Team affiliation dates overlap with #{overlapping_affiliation.organization.name}"
    )
  end
end
