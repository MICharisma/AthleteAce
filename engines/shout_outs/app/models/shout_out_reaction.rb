class ShoutOutReaction < ApplicationRecord
  KINDS = { "fire" => "Fire", "love" => "Love", "legend" => "Legend" }.freeze
  belongs_to :shout_out
  belongs_to :reactor, class_name: ShoutOuts.account_class_name
  validates :kind, inclusion: { in: KINDS.keys }

  after_create_commit do
    ShoutOuts.track "shout_out_reacted", reactor, shout_out_id: shout_out_id, kind: kind
  end
end
