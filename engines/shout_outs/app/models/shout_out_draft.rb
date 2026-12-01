class ShoutOutDraft < ApplicationRecord
  belongs_to :author, class_name: ShoutOuts.account_class_name
  include ShoutOutTargeting
  has_many :target_links, -> { order(:position) }, class_name: "ShoutOutTarget", autosave: true, dependent: :delete_all

  include ShoutOuts::Message
  include ShoutOuts::Style
  has_many :shout_outs, dependent: :nullify
  validate :recorded_target

  private

  def recorded_target
    errors.add(:target, "must include an available recipient") unless targets_available?
  end
end
