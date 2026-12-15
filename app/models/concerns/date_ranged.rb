module DateRanged
  extend ActiveSupport::Concern

  included do
    scope :overlapping, ->(from, through) { where(end_date: [ nil, from.. ], start_date: [ nil, ..through ]) }
    scope :in_force_on, ->(date) { overlapping date, date }
    scope :current, -> { in_force_on Date.current }
  end
end
