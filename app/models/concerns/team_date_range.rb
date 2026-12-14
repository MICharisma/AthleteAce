module TeamDateRange
  extend ActiveSupport::Concern

  included do
    include SeedObservation
    include DateRanged

    belongs_to :team

    validates :end_date, comparison: { greater_than_or_equal_to: :start_date }, if: -> { start_date && end_date }

    scope :chronological, -> { order Arel.sql("start_date ASC NULLS FIRST") }
  end

  private

  def overlapping_ranges
    self.class.where(team_id: team_id).where.not(id: id).overlapping(start_date, end_date)
  end

  def ordered_range?
    !(start_date && end_date && end_date < start_date)
  end
end
