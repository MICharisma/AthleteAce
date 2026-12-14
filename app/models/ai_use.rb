# frozen_string_literal: true

class AiUse < ApplicationRecord
  belongs_to :actor, polymorphic: true, optional: true

  scope :failed, -> { where.not(error: nil) }

  def self.record!(usage)
    create!(usage.to_h.slice(:feature, :model, :input_tokens, :output_tokens, :latency_ms, :estimated_usd, :error)
      .merge(actor: usage.actor.is_a?(ActiveRecord::Base) ? usage.actor : nil))
  end

  def readonly? = persisted?
end
