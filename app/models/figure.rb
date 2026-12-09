class Figure < ApplicationRecord
  include SeedObservation
  include AdoptsMainCharacterCode

  UNNAMED = "Unnamed athlete".freeze
  SEARCH_SQL = "unaccent(CONCAT_WS(' ', figures.name, figures.first_name, figures.last_name, " \
    "array_to_string(figures.nicknames, ' '), array_to_string(figures.alternate_names, ' ')))".freeze

  has_many :players, dependent: :restrict_with_error, inverse_of: :figure
  has_many :asset_representations, as: :subject, dependent: :destroy
  belongs_to :primary_portrait, class_name: "AssetRepresentation", optional: true
  validate :primary_portrait_matches_figure
  has_many :staff_tenures, dependent: :restrict_with_error
  has_many :figure_business_relationships, dependent: :restrict_with_error
  has_many :businesses, -> { distinct }, through: :figure_business_relationships
  has_many :figure_practice_relationships, dependent: :restrict_with_error
  has_many :attributed_statements, dependent: :restrict_with_error
  has_many :observed_statements, class_name: "AttributedStatement", foreign_key: :observer_id,
    inverse_of: :observer, dependent: :restrict_with_error
  has_many :authored_attestations, class_name: "Attestation", foreign_key: :author_id,
    inverse_of: :author, dependent: :restrict_with_error
  has_one :main_character_sync, dependent: :delete
  has_many :main_character_names, dependent: :delete_all

  # Name forms by purpose. A source such as MainCharacter may set them directly; when it
  # doesn't, they are built from first_name and last_name.
  before_validation :fill_name_forms

  validates :name, :short_name, :sort_name, :entity_code, presence: true
  validates :entity_code, uniqueness: true

  # With MainCharacter enabled, a Figure MainCharacter has answered for matches only the names
  # MainCharacter lets AthleteAce search (its search forms, nicknames included), and one
  # whose name MainCharacter withholds matches nothing. Figures MainCharacter hasn't been asked
  # about yet match their own name columns.
  MAIN_CHARACTER_SEARCH_SQL = <<~SQL.squish.freeze
    (NOT EXISTS (SELECT 1 FROM main_character_names WHERE main_character_names.figure_id = figures.id AND main_character_names.purpose = 'referring')
      AND #{SEARCH_SQL} ILIKE unaccent(:pattern))
    OR EXISTS (SELECT 1 FROM main_character_names WHERE main_character_names.figure_id = figures.id AND main_character_names.purpose = 'referring'
      AND main_character_names.state = 'current' AND main_character_names.display_name IS NOT NULL
      AND (unaccent(main_character_names.display_name) ILIKE unaccent(:pattern)
        OR EXISTS (SELECT 1 FROM jsonb_array_elements(main_character_names.search_forms) AS form
          WHERE unaccent(form->>'exact_text') ILIKE unaccent(:pattern))))
  SQL

  scope :matching_name, ->(query) {
    pattern = "%#{sanitize_sql_like(query)}%"
    MainCharacterNames.enabled? ? where(MAIN_CHARACTER_SEARCH_SQL, pattern: pattern) : where("#{SEARCH_SQL} ILIKE unaccent(?)", pattern)
  }

  # The name to show for this figure. With MainCharacter enabled, that is the name MainCharacter
  # authorizes (main_character_names): a neutral label when MainCharacter has none AthleteAce may
  # show, and the figure's own name until MainCharacter has been asked. The name columns
  # stay AthleteAce's source data and are never overwritten from MainCharacter.
  def display_name(purpose: "referring")
    own = purpose == "short" ? short_name : name
    return own unless MainCharacterNames.enabled?

    row = main_character_name(purpose)
    row ? row.label || MainCharacterNames::NEUTRAL : own
  end

  # MainCharacter has no name AthleteAce may show for this figure. Games leave such
  # figures out, since a neutral label can't be an answer.
  def name_withheld?(purpose: "referring")
    return false unless MainCharacterNames.enabled?

    row = main_character_name(purpose)
    row.present? && row.label.nil?
  end

  def main_character_name(purpose)
    main_character_names.find { it.purpose == purpose }
  end

  private

  def primary_portrait_matches_figure
    errors.add :primary_portrait, "must belong to this Figure" if primary_portrait && primary_portrait.subject != self
  end

  # Changing a name part rebuilds every form that the same change didn't set.
  def fill_name_forms
    rebuild = will_save_change_to_first_name? || will_save_change_to_last_name?
    parts = [first_name, last_name].map { it.to_s.strip }
    fill = lambda do |form, value|
      self[form] = value if self[form].blank? || (rebuild && !will_save_change_to_attribute?(form))
    end
    fill.call "name", parts.compact_blank.join(" ").presence || UNNAMED
    fill.call "name_segments", parts.compact_blank.presence || [name]
    fill.call "short_name", parts.last.presence || parts.first.presence || name
    fill.call "sort_name", parts.reverse.compact_blank.join(", ").presence || name
  end
end
