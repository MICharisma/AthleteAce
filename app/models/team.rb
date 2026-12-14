class Team < ApplicationRecord
  NORMALIZED_NAME_SQL = "REGEXP_REPLACE(LOWER(BTRIM(CONCAT_WS(' ', NULLIF(BTRIM(territory), ''), NULLIF(BTRIM(mascot), '')))), '\\s+', ' ', 'g')".freeze

  include HasLogos
  has_many :staff_tenures, dependent: :restrict_with_error
  include Engagements::Engageable
  include Ratable
  before_validation :assign_palette_text_color

  belongs_to :league
  belongs_to :stadium, optional: true
  belongs_to :represented_country, class_name: "Country", optional: true, inverse_of: :national_teams
  has_many :players
  has_many :jersey_number_assignments, dependent: :destroy
  has_many :uniforms, dependent: :destroy
  has_many :contracts, dependent: :nullify
  has_many :contract_players, through: :contracts, source: :player
  has_many :stints, dependent: :restrict_with_error
  has_many :rosters, through: :campaigns
  has_many :appearances, through: :contestants
  has_many :organization_affiliations, dependent: :destroy
  has_many :organizations, through: :organization_affiliations
  has_one :current_organization_affiliation, -> { current.order(start_date: :desc, created_at: :desc) }, class_name: "OrganizationAffiliation"
  has_one :current_organization, through: :current_organization_affiliation, source: :organization
  has_many :memberships, dependent: :destroy
  has_many :campaigns, dependent: :destroy
  has_many :title_awards, through: :campaigns
  has_one :active_membership, -> { where(active: true) }, class_name: "Membership"
  has_one :division, through: :active_membership
  has_one :conference, through: :active_membership
  has_many :contestants, through: :campaigns
  has_many :contests, through: :contestants
  has_many :activations, through: :campaigns
  has_many :team_namings, dependent: :destroy
  has_many :nicknames, -> { distinct }, through: :team_namings
  has_many :tenancies, dependent: :destroy

  delegate :sport, to: :league
  delegate :city, :state, to: :stadium, allow_nil: true

  scope :national, -> { where.not(represented_country_id: nil) }
  scope :clubs, -> { where(represented_country_id: nil) }

  scope :matching_name, ->(query) {
    where("CONCAT_WS(' ', teams.territory, teams.mascot, teams.abbreviation) ILIKE ?", "%#{sanitize_sql_like(query)}%")
  }

  def self.normalized_name(value)
    value.to_s.squish.downcase
  end

  def self.ambiguous_names(teams = nil)
    if teams.nil? || (teams.is_a?(ActiveRecord::Relation) && !teams.loaded?)
      (teams || all)
        .except(:order, :select)
        .group(Arel.sql(NORMALIZED_NAME_SQL))
        .having("COUNT(*) > 1")
        .pluck(Arel.sql(NORMALIZED_NAME_SQL))
        .reject(&:blank?)
        .to_set
    else
      teams
        .filter_map { |team| normalized_name(team.name).presence }
        .tally
        .each_with_object(Set.new) { |(key, count), names| names << key if count > 1 }
    end
  end

  def name
    [ territory, mascot ].compact_blank.join(" ")
  end
  alias :full_name :name

  # A national team's country is the one it represents; a club's is its stadium's.
  def country
    represented_country || stadium&.country
  end

  def league_sport_label(style: :full, include_sport: true)
    league&.context_label(style: style, include_sport: include_sport)
  end

  def name_with_context(style: :full, include_sport: true, separator: " · ")
    [ name, league_sport_label(style: style, include_sport: include_sport) ].compact_blank.join(separator)
  end

  def name_ambiguous?(ambiguous_names = nil)
    key = self.class.normalized_name(name)
    return false if key.blank?
    return ambiguous_names.include?(key) unless ambiguous_names.nil?

    self.class.where.not(id: id).where("#{NORMALIZED_NAME_SQL} = ?", key).exists?
  end

  def disambiguated_name(ambiguous_names: nil, always: false, style: :full, include_sport: true, separator: " · ")
    if always || name_ambiguous?(ambiguous_names)
      name_with_context(style: style, include_sport: include_sport, separator: separator)
    else
      name
    end
  end

  # The territory, mascot, abbreviation and stadium columns cache the current
  # values. A name falls back to that cache, since it still identifies the
  # franchise; a stadium does not, since today's venue would misstate history.
  def name_on(date)
    (date && team_namings.in_force_on(date).first&.name.presence) || name
  end

  def stadium_on(date)
    tenancies.home.in_force_on(date).first&.stadium if date
  end

  def tier_lists_presentation
    {
      eyebrow: [ league&.name, conference&.name ].compact_blank.join(" · "),
      title: name,
      subtitle: [ abbreviation, stadium&.name ].compact_blank.join(" · "),
      badges: [ league&.name, conference&.name, division&.name ].compact_blank.uniq,
      stats: {
        "Founded" => founded_year,
        "Players" => players.size.positive? ? players.size : nil
      },
      colors: [ primary_color, secondary_color ].select { |c| TeamPalette.valid_color?(c) }
    }
  end


  # Define which attributes can be searched via Ransack
  def self.ransackable_attributes(auth_object = nil)
    [ "created_at", "id", "league_id", "mascot", "stadium_id", "territory", "updated_at" ]
  end

  # Define which associations can be searched via Ransack
  def self.ransackable_associations(auth_object = nil)
    [ "active_membership", "campaigns", "conference", "current_organization", "current_organization_affiliation", "division", "league", "memberships", "organization_affiliations", "organizations", "players", "ratings", "stadium" ]
  end

  private

  def assign_palette_text_color
    if will_save_change_to_primary_color? || text_color.blank?
      self.text_color = TeamPalette.text_color(primary_color)
    end
  end
end
