module AthleteAceShoutOutPost
  extend ActiveSupport::Concern

  include Moderatable

  included do
    validates :payment_method, inclusion: { in: %w[credit stripe] }
    has_many :stripe_purchases, dependent: :restrict_with_error
    after_reserve_credit :record_submission

    scope :matching_text, ->(query) {
      joins(:created_by).where("shout_outs.target_name ILIKE :term OR shout_outs.message ILIKE :term OR CONCAT_WS(' ', '@' || aces.username, aces.display_name) ILIKE :term",
        term: "%#{sanitize_sql_like(query)}%")
    }
  end

  def moderation_snapshot
    super.merge("target_type" => target_links.first&.target_type, "target_id" => target_links.first&.target_id,
      "targets" => target_links.map { |link| link.slice(:target_type, :target_id, :name) })
  end

  private

  def record_submission
    super unless funding_status == "unfunded"
  end
end
