class ShoutOutTarget < ApplicationRecord
  belongs_to :shout_out, optional: true
  belongs_to :shout_out_draft, optional: true
  belongs_to :target, polymorphic: true, optional: true
  belongs_to :player, optional: true
  belongs_to :team, optional: true
  belongs_to :league, optional: true

  def handler
    ShoutOuts::TargetHandler.registry[target_type]&.new(target) if target
  end
end
