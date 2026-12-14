# frozen_string_literal: true

module Moderatable
  extend ActiveSupport::Concern

  included do
    belongs_to :created_by, class_name: "Ace", optional: true
    has_many :decision_evaluations, as: :subject

    include MixingBoard::Moderatable
    include MixingBoard::Visibility

    scope :pending_review, -> { where(moderation_status: "pending") }

    around_create :check_posting_access
  end

  private

  def check_posting_access(&block)
    created_by ? created_by.with_posting_access(&block) : block.call
  end
end
