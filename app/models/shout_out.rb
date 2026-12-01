class ShoutOut < ApplicationRecord
  include Moderatable
  include ShoutOuts::Message
  include ShoutOutStyle
  include ShoutOutTargeting
  has_many :target_links, -> { order(:position) }, class_name: "ShoutOutTarget", autosave: true, dependent: :delete_all
  belongs_to :shout_out_draft, optional: true
  has_many :stripe_purchases, dependent: :restrict_with_error
  has_many :shout_out_reports, dependent: :restrict_with_error
  has_many :shout_out_reactions, dependent: :delete_all
  has_many :shout_out_boosts, dependent: :restrict_with_error
  has_many :shout_out_views, dependent: :delete_all
  scope :live, -> { approved.where(funding_status: "spent") }
  after_update_commit :refresh_public_feed, if: -> { saved_change_to_moderation_status? && saved_change_to_moderation_status.include?("approved") }
  scope :matching_text, ->(query) {
    joins(:created_by).where("shout_outs.target_name ILIKE :term OR shout_outs.message ILIKE :term OR CONCAT_WS(' ', '@' || aces.username, aces.display_name) ILIKE :term",
      term: "%#{sanitize_sql_like(query)}%")
  }
  attr_readonly :message, :blast, :boom, :bid_cents, :target_name, :created_by_id, :payment_method
  before_validation :snapshot_targets, on: :create
  validates :bid_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :payment_method, inclusion: { in: %w[credit stripe] }
  validates :moderation_status, inclusion: { in: [ "pending" ] }, on: :create
  validate(on: :create) { errors.add(:target, "must include an available player, team, or player season") unless targets_available? }

  # Posts with a target that belongs now to any of the context ids, such as
  # placed_in(:team, team.id). Each target type decides what it belongs to.
  scope :placed_in, ->(kind, ids, types: nil) { where(id: ShoutOutTarget.in_context(kind, ids, types: types).select(:shout_out_id)) }
  # Cards show each target's avatar and the first target's team colors.
  scope :for_cards, -> { preload(:created_by, target_links: :target) }

  def targets=(records)
    raise ActiveRecord::ReadonlyAttributeError, :targets if persisted?

    super
  end

  def moderation_snapshot
    super.merge("target_type" => target_links.first&.target_type, "target_id" => target_links.first&.target_id,
      "targets" => target_links.map { |link| link.slice(:target_type, :target_id, :name) })
  end

  def name
    "#{target_name} shout-out"
  end

  def live?
    approved? && funding_status == "spent"
  end

  def boosted_cents
    shout_out_boosts.sum { |boost| boost.status == "spent" ? boost.amount_cents : 0 }
  end

  def reserve_credit!
    with_lock(requires_new: true) do
      return unless funding_status == "unfunded"
      CreditAccount.for(created_by).apply!(source: self, kind: "reserve", available_delta: -bid_cents, reserved_delta: bid_cents)
      update!(funding_status: "reserved")
      record_submission
      Ahoy::Event.track "shout_out_funded", user: created_by, **funding_event_properties
    end
  end

  def settle_review!(action)
    if action == "reopen" || funding_status == "refunded"
      raise Moderation::Review::Conflict, "This post was credited back. Submit a new funded shout-out for another review."
    end
    if funding_status == "unfunded"
      raise Moderation::Review::Conflict, "Payment has not completed."
    end
    raise Moderation::Review::Conflict, "The target no longer exists. Reject this submission to release its credit." if action == "approve" && !targets_available?
    account = CreditAccount.for(created_by)
    case action
    when "approve"
      account.apply!(source: self, kind: "capture", available_delta: 0, reserved_delta: -bid_cents)
      update!(funding_status: "spent")
    when "reject"
      account.apply!(source: self, kind: "release", available_delta: bid_cents, reserved_delta: -bid_cents)
      update!(funding_status: "refunded")
    when "hide"
      account.apply!(source: self, kind: "refund", available_delta: bid_cents)
      shout_out_boosts.spent.each(&:refund!)
      update!(funding_status: "refunded")
    end
  end

  def funding_event_properties
    { shout_out_id: id, target_type: target_links.first.target_type, payment_method: payment_method, bid_cents: bid_cents }.tap do |properties|
      properties[:target_types] = target_links.map(&:target_type) if target_links.size > 1
    end
  end

  private

  def snapshot_targets
    target_links.each do |link|
      next unless (handler = link.handler)&.available?

      link.name = handler.label
    end
    self.target_name ||= target_links.filter_map(&:name).to_sentence
  end

  def refresh_public_feed
    if moderation_status == "hidden"
      Turbo::StreamsChannel.broadcast_remove_to "public_shout_outs", target: "shout_out_#{id}"
    else
      Turbo::StreamsChannel.broadcast_refresh_to "public_shout_outs", request_id: nil
    end
  end

  def record_submission
    super unless funding_status == "unfunded"
  end
end
