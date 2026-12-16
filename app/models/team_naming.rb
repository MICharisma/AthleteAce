class TeamNaming < ApplicationRecord
  include TeamDateRange

  belongs_to :nickname, optional: true

  validate :nonoverlapping_period

  def name
    display_name.presence || [ territory, nickname&.text ].compact_blank.join(" ")
  end

  def year_bounds
    if details["bounds"] == "season_level" && details["first_season"].present?
      first_part = details["first_season"].to_s.split("-SEASON_").last
      last_part = details["last_season"].to_s.split("-SEASON_").last
      [ first_part[/\d{4}/]&.to_i, last_part&.scan(/\d{4}/)&.last&.to_i ]
    else
      [ start_date&.year, end_date&.year ]
    end
  end

  def years_label(active: nil)
    first_year, last_year = year_bounds
    return if first_year.nil? && last_year.nil?

    ongoing = if end_date.nil?
      active.nil? ? (details["bounds"] != "season_level" || team&.active_membership.present?) : active
    else
      false
    end

    if ongoing && first_year
      "#{first_year}–present"
    elsif first_year && last_year
      first_year == last_year ? first_year.to_s : "#{first_year}–#{last_year}"
    else
      (first_year || last_year).to_s
    end
  end

  def matches_query?(query)
    needle = query.to_s.strip.downcase
    return false if needle.blank?

    [ display_name, territory, nickname&.text, abbreviation, name ].compact_blank.join(" ").downcase.include?(needle)
  end

  private

  def nonoverlapping_period
    return unless team_id && ordered_range?

    errors.add :base, "Namings for this team cannot overlap" if overlapping_ranges.exists?
  end
end
