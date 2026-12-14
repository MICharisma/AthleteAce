class FigurePracticeRelationship < ApplicationRecord
  include TemporalClaim
  include Attested
  include ReviewedClaim

  PREDICATES = %w[participates_in recommends teaches endorses].freeze

  belongs_to :figure
  belongs_to :protocol, optional: true
  has_many :practice_connections, dependent: :delete_all
  has_many :practices, -> { by_name }, through: :practice_connections
  has_many :attributed_statements, dependent: :restrict_with_error

  enum :predicate, PREDICATES.index_with(&:itself), validate: true

  scope :with_predicate, ->(predicate) { where(predicate: predicate) if predicate }

  def targeted?
    protocol_id.present? || practice_connections.exists?
  end

  private

  def review_targets
    { "protocol" => identity(protocol, "description", "routine"),
      "practices" => practices.reload.map { identity(it) } }
  end

  def target_problems
    targeted? ? [] : [ "Name a Protocol or at least one Practice." ]
  end
end
