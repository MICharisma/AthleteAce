class ShoutOut < ApplicationRecord
  include ShoutOuts::Message
  include ShoutOuts::Style
  include ShoutOutTargeting
  has_many :target_links, -> { order(:position) }, class_name: "ShoutOutTarget", autosave: true, dependent: :delete_all
  belongs_to :created_by, class_name: ShoutOuts.account_class_name
  belongs_to :shout_out_draft, optional: true
  has_many :shout_out_reports, dependent: :restrict_with_error
  has_many :shout_out_reactions, dependent: :delete_all
  has_many :shout_out_boosts, dependent: :restrict_with_error
  has_many :shout_out_views, dependent: :delete_all
  scope :live, -> { approved.where(funding_status: "spent") }
  after_update_commit :refresh_public_feed, if: -> { saved_change_to_moderation_status? && saved_change_to_moderation_status.include?("approved") }
  scope :approved, -> { where(moderation_status: "approved") }
  scope :matching_text, ->(query) {
    where("target_name ILIKE :term OR message ILIKE :term", term: "%#{sanitize_sql_like(query)}%")
  }
  define_model_callbacks :reserve_credit, only: :after
  before_save :set_publication_time

  attr_readonly :message, :blast, :boom, :bid_cents, :target_name, :created_by_id, :payment_method
  before_validation :snapshot_targets, on: :create
  validates :bid_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :payment_method, presence: true
  validates :moderation_status, inclusion: { in: %w[pending approved rejected hidden] }
  validates :moderation_status, inclusion: { in: [ "pending" ] }, on: :create
  validate(on: :create) { errors.add(:target, "must include an available recipient") unless targets_available? }

  # Posts with a target that belongs now to any of the context ids, such as
  # placed_in(:team, team.id). Each target type decides what it belongs to.
  scope :placed_in, ->(kind, ids, types: nil) { where(id: ShoutOutTarget.in_context(kind, ids, types: types).select(:shout_out_id)) }
  # Cards show each target's avatar and the first target's team colors.
  scope :for_cards, -> { preload(:created_by, target_links: :target) }

  def targets=(records)
    raise ActiveRecord::ReadonlyAttributeError, :targets if persisted?

    super
  end

  include ShoutOuts.post_extension_name.constantize if ShoutOuts.post_extension_name

  def approved?
    moderation_status == "approved"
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
      run_callbacks(:reserve_credit) do
        ShoutOuts.funding_adapter.call.apply!(account: created_by, source: self, kind: "reserve",
          available_delta: -bid_cents, reserved_delta: bid_cents)
        update!(funding_status: "reserved")
      end
      ShoutOuts.track "shout_out_funded", created_by, **funding_event_properties
    end
  end

  def settle_review!(action)
    if action == "reopen" || funding_status == "refunded"
      raise ShoutOuts::ReviewConflict, "This post was credited back. Submit a new funded shout-out for another review."
    end
    if funding_status == "unfunded"
      raise ShoutOuts::ReviewConflict, "Payment has not completed."
    end
    raise ShoutOuts::ReviewConflict, "The target no longer exists. Reject this submission to release its credit." if action == "approve" && !targets_available?
    funding = ShoutOuts.funding_adapter.call
    case action
    when "approve"
      funding.apply!(account: created_by, source: self, kind: "capture", available_delta: 0, reserved_delta: -bid_cents)
      update!(funding_status: "spent")
    when "reject"
      funding.apply!(account: created_by, source: self, kind: "release", available_delta: bid_cents, reserved_delta: -bid_cents)
      update!(funding_status: "refunded")
    when "hide"
      funding.apply!(account: created_by, source: self, kind: "refund", available_delta: bid_cents)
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

  def set_publication_time
    self.published_at ||= Time.current if approved?
  end
end
