# frozen_string_literal: true

module Moderatable
  extend ActiveSupport::Concern

  included do
    belongs_to :created_by, class_name: "Ace", optional: true
    has_many :decision_evaluations, as: :subject

    include MixingBoard::Moderatable
    include MixingBoard::Visibility

    # Engagements::Engageable defines visible_to as a named scope that only
    # leaves out records the viewer hid. A named scope sits on the class itself,
    # so it would shadow MixingBoard's moderation visibility and show pending
    # work to everyone. Remove it; unhidden_for covers hidden records.
    singleton_class.remove_method(:visible_to) if singleton_class.instance_methods(false).include?(:visible_to)

    around_create :check_posting_access
  end

  private

  def check_posting_access(&block)
    created_by ? created_by.with_posting_access(&block) : block.call
  end
end
