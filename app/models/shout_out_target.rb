class ShoutOutTarget < ApplicationRecord
  include ShoutOuts::TargetLink
  belongs_to :shout_out, optional: true
  belongs_to :shout_out_draft, optional: true
  belongs_to :target, polymorphic: true, optional: true

  def handler
    ShoutOuts::TargetHandler.registry[target_type]&.new(target) if target
  end
end
