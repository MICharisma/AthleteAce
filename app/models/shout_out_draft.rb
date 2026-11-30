class ShoutOutDraft < ApplicationRecord
  belongs_to :ace
  include ShoutOutTargeting
  has_many :target_links, -> { order(:position) }, class_name: "ShoutOutTarget", autosave: true, dependent: :delete_all

  include ShoutOuts::Message
  include ShoutOutStyle
  has_many :shout_outs, dependent: :nullify
  validate :recorded_target

  private

  def recorded_target
    errors.add(:target, "must include an available player, team, or player season") unless targets_available?
  end
end
