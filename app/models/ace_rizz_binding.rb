class AceRizzBinding < ApplicationRecord
  STATUSES = %w[active disconnected].freeze

  belongs_to :ace

  validates :rizz_sub, :operation_id, presence: true
  validates :status, inclusion: { in: STATUSES }

  scope :active, -> { where(status: "active") }

  def active?
    status == "active"
  end
end
