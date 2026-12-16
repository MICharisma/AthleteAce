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

  scope :by_name, -> { order(:territory, :mascot, :id) }
  scope :national, -> { where.not(represented_country_id: nil) }
  scope :clubs, -> { where(represented_country_id: nil) }

  scope :matching_name, ->(query) {
    pattern = "%#{sanitize_sql_like(query)}%"
    where(
      "CONCAT_WS(' ', teams.territory, teams.mascot, teams.abbreviation) ILIKE :pattern OR EXISTS (" \
      "SELECT 1 FROM team_namings " \
      "LEFT JOIN nicknames ON nicknames.id = team_namings.nickname_id " \
      "WHERE team_namings.team_id = teams.id " \
      "AND CONCAT_WS(' ', team_namings.display_name, team_namings.territory, nicknames.text, team_namings.abbreviation) ILIKE :pattern" \
      ")",
      pattern: pattern
    )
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

  def self.same_league_ambiguous_names(teams = nil)
    if teams.nil? || (teams.is_a?(ActiveRecord::Relation) && !teams.loaded?)
      (teams || all)
        .except(:order, :select)
        .group(:league_id, Arel.sql(NORMALIZED_NAME_SQL))
        .having("COUNT(*) > 1")
        .pluck(:league_id, Arel.sql(NORMALIZED_NAME_SQL))
        .reject { |_, name| name.blank? }
        .to_set
    else
      teams
        .filter_map { |team| [ team.league_id, normalized_name(team.name) ] if team.league_id && normalized_name(team.name).present? }
        .tally
        .each_with_object(Set.new) { |(pair, count), pairs| pairs << pair if count > 1 }
    end
  end

  def name
    [ territory, mascot ].compact_blank.join(" ")
  end
  alias :full_name :name

  def country
    represented_country || stadium&.country
  end

  def league_sport_label(style: :full, include_sport: true)
    league&.context_label(style: style, include_sport: include_sport)
  end

  def years_label
    start_years = []
    end_years = []

    campaign_rows = if association(:campaigns).loaded?
      campaigns.filter_map do |campaign|
        season = campaign.season
        [ season.year&.number, season.start_date, season.end_date ] if season
      end
    elsif persisted?
      campaigns.joins(:season).left_joins(season: :year).pluck("years.number", "seasons.start_date", "seasons.end_date")
    else
      []
    end

    campaign_rows.each do |year_number, start_date, end_date|
      start_years << (year_number || start_date&.year)
      end_years << (end_date&.year || year_number)
    end

    namings = association(:team_namings).loaded? ? team_namings.to_a : (persisted? ? team_namings.to_a : [])
    namings.each do |naming|
      first_year, last_year = naming.year_bounds
      start_years << first_year
      end_years << last_year
    end

    start_years << founded_year if founded_year

    first_year = start_years.compact.min
    return unless first_year

    has_active = persisted? && active_membership.present?
    open_explicit_naming = campaign_rows.empty? && namings.any? do |naming|
      naming.start_date.present? && naming.end_date.nil? && naming.details["bounds"] != "season_level"
    end

    if has_active || open_explicit_naming
      "#{first_year}–present"
    else
      last_year = end_years.compact.max || first_year
      first_year == last_year ? first_year.to_s : "#{first_year}–#{last_year}"
    end
  end

  def context_label(style: :full, include_sport: true, separator: " · ", include_years: :auto, same_league_ambiguous_names: nil)
    parts = [ league_sport_label(style: style, include_sport: include_sport) ]
    show_years = include_years == :always || (include_years == :auto && same_league_name_ambiguous?(same_league_ambiguous_names))
    parts << years_label if show_years
    parts.compact_blank.join(separator).presence
  end

  def name_with_context(style: :full, include_sport: true, separator: " · ", include_years: :auto, same_league_ambiguous_names: nil)
    [ name, context_label(style: style, include_sport: include_sport, separator: separator, include_years: include_years, same_league_ambiguous_names: same_league_ambiguous_names) ].compact_blank.join(separator)
  end

  def name_ambiguous?(ambiguous_names = nil)
    key = self.class.normalized_name(name)
    return false if key.blank?
    return ambiguous_names.include?(key) unless ambiguous_names.nil?

    self.class.where.not(id: id).where("#{NORMALIZED_NAME_SQL} = ?", key).exists?
  end

  def same_league_name_ambiguous?(ambiguous_pairs = nil)
    key = self.class.normalized_name(name)
    return false if key.blank? || league_id.blank?
    return ambiguous_pairs.include?([ league_id, key ]) unless ambiguous_pairs.nil?

    self.class.where(league_id: league_id).where.not(id: id).where("#{NORMALIZED_NAME_SQL} = ?", key).exists?
  end

  def disambiguated_name(ambiguous_names: nil, always: false, style: :full, include_sport: true, separator: " · ", include_years: :auto, same_league_ambiguous_names: nil)
    if always || name_ambiguous?(ambiguous_names)
      name_with_context(style: style, include_sport: include_sport, separator: separator, include_years: include_years, same_league_ambiguous_names: same_league_ambiguous_names)
    else
      name
    end
  end

  def matching_historical_namings(query)
    current_key = self.class.normalized_name(name)
    namings = association(:team_namings).loaded? ? team_namings.to_a : team_namings.includes(:nickname).to_a
    namings
      .sort_by { |naming| [ naming.start_date ? 1 : 0, naming.start_date || Date.new(1, 1, 1), naming.id.to_s ] }
      .select { |naming| naming.matches_query?(query) && self.class.normalized_name(naming.name) != current_key }
  end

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


  def self.ransackable_attributes(auth_object = nil)
    [ "created_at", "id", "league_id", "mascot", "stadium_id", "territory", "updated_at" ]
  end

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
