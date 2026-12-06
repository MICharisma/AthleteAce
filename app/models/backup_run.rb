# frozen_string_literal: true

# Records each PostgreSQL backup execution, upload checksum, and retention outcome.
class BackupRun < ApplicationRecord
  STATUSES = %w[running succeeded failed skipped].freeze
  TRIGGERS = %w[scheduled manual].freeze

  validates :status, inclusion: { in: STATUSES }
  validates :trigger, inclusion: { in: TRIGGERS }
  validates :database_name, :started_at, presence: true
  validates :pruned_count, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  scope :recent, -> { order(started_at: :desc, id: :desc) }
  scope :succeeded, -> { where(status: "succeeded") }
  scope :failed, -> { where(status: "failed") }

  def running?
    status == "running"
  end

  def succeeded?
    status == "succeeded"
  end

  def failed?
    status == "failed"
  end

  def skipped?
    status == "skipped"
  end

  def duration_seconds
    return nil unless started_at && finished_at

    finished_at - started_at
  end
end
