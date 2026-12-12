class Rating < ApplicationRecord
  SCALE = SharedRatings::Scales.standard(
    key: "athleteace.rating", version: 2, question: "How do you rate this entity?",
    low_label: "Low", high_label: "High"
  )
  HIGH_AFFINITY_THRESHOLD = 250

  normalizes :notes, with: PlainText::NORMALIZER

  belongs_to :ace
  belongs_to :spectrum
  belongs_to :rated, polymorphic: true

  after_save { MixingBoard::AutomaticApproval.record!(self, scores: [value]) if saved_change_to_value? }
  before_save :review_note, if: -> { new_record? || will_save_change_to_notes? }
  after_create :record_revision
  after_update :record_revision, if: -> { saved_changes.keys.intersect? %w[value notes archived spectrum_id rated_type rated_id] }
  before_destroy { RatingRevision.record! reload, operation: "remove" }
  
  # Validations
  validates :notes, length: { maximum: 2000 }, allow_nil: true
  validates :value, presence: true, 
                   numericality: { 
                     only_integer: true, 
                     greater_than_or_equal_to: SCALE.minimum,
                     less_than_or_equal_to: SCALE.maximum
                   }
  
  # Scopes
  scope :by_ace, ->(ace) { where(ace: ace) }
  scope :by_spectrum, ->(spectrum) { where(spectrum: spectrum) }
  scope :for_rated, ->(rated) { where(rated: rated) }
  scope :positive, -> { where('value > 0') }
  scope :negative, -> { where('value < 0') }
  scope :neutral, -> { where(value: 0) }
  scope :recent, -> { order(created_at: :desc) }
  scope :active, -> { where(archived: false) }
  scope :archived, -> { where(archived: true) }
  
  # Methods
  def positive?
    value > 0
  end
  
  def negative?
    value < 0
  end
  
  def neutral?
    value == 0
  end
  
  # Normalized value between 0 and 1 for display purposes
  def normalized_value
    SCALE.position value
  end
  
  # Percentage value (0-100) for display purposes
  def percentage_value
    (normalized_value * 100).round
  end

  def notes_for(viewer)
    notes if moderation_status == "approved" || viewer == ace
  end

  def moderation_snapshot
    attributes.slice("id", "notes")
  end

  def admin_display
    rated_label = rated.try(:name) || rated_type
    {
      type_label: "Rating",
      title: "#{spectrum&.name || 'Spectrum'} rating on #{rated_label}",
      subtitle: nil,
      fields: {
        "Rated" => "#{rated_type}: #{rated.try(:name) || rated_id}",
        "Spectrum" => spectrum&.name,
        "Value" => value,
        "Notes" => notes
      }.compact_blank
    }
  end

  private

  def review_note
    # A trusted UGC snapshot can already contain a decision for this revision.
    return if new_record? && will_save_change_to_moderation_status?

    self.moderation_revision += 1 if persisted?
    moderation_status_will_change!
    self.moderation_status = ace.admin? || notes.blank? ? "approved" : "pending"
  end

  def record_revision
    RatingRevision.record! self, operation: archived? ? "archive" : "set"
  end
end
