module SearchesHelper
  def shell_search_placeholder
    { "play" => "Search players, teams, places", "feed" => "Search shout-outs, players, teams",
      "mod" => "Search the queue and aces", "admin" => "Search aces, data, settings" }.fetch(current_side)
  end

  def shell_search_name(record)
    return record.public_name if record.is_a?(Ace)
    return "#{record.target_name}: #{record.message.truncate(100)}" if record.is_a?(ShoutOut) && current_side == "feed"
    return moderation_item_name(record) if record.is_a?(Highlight)
    person_name(record)
  end

  def shell_search_subtitle(record, query: nil, teams: nil)
    return record.handle if record.is_a?(Ace)
    return shell_search_team_subtitle(record, query: query, teams: teams) if record.is_a?(Team)

    record.model_name.human
  end

  def shell_search_team_subtitle(team, query:, teams:)
    matched_namings = query.present? ? team.matching_historical_namings(query) : []
    naming_labels = matched_namings.map do |naming|
      years = naming.years_label
      years ? "#{naming.name} (#{years})" : naming.name
    end

    same_league_db = (@same_league_ambiguous_team_names ||= Team.same_league_ambiguous_names)
    collides_in_league = team.same_league_name_ambiguous?(same_league_db) ||
      shell_search_team_result_collision?(team, query: query, teams: teams)

    parts = [ team.model_name.human, team.league_sport_label(style: :short) ]
    if naming_labels.any?
      parts.concat(naming_labels)
      parts << team.years_label if collides_in_league && matched_namings.all? { |naming| naming.years_label.blank? }
    elsif collides_in_league
      parts << team.years_label
    end
    parts.compact_blank.join(" · ")
  end

  def shell_search_team_result_collision?(team, query:, teams:)
    candidates = Array(teams).select { |candidate| candidate.league_id == team.league_id }
    return false if candidates.size < 2

    counts = Hash.new(0)
    names_by_team_id = {}
    candidates.each do |candidate|
      names = [ Team.normalized_name(candidate.name) ]
      if query.present?
        names.concat(candidate.matching_historical_namings(query).map { |naming| Team.normalized_name(naming.name) })
      end
      unique_names = names.compact_blank.uniq
      names_by_team_id[candidate.id] = unique_names
      unique_names.each { |name| counts[name] += 1 }
    end

    names_by_team_id.fetch(team.id, []).any? { |name| counts[name] > 1 }
  end

  def shell_search_path(record)
    if record.is_a?(ShoutOut) && current_side == "feed"
      feed_post_path(record)
    elsif record.is_a?(Ace)
      current_side == "admin" ? admin_person_path(record) : ace_profile_path(record, side: current_side)
    elsif Moderation::Policy::QUEUE_TYPES.value?(record.class)
      moderation_item_path(type: record.class.name, id: record.id)
    else
      polymorphic_path(record, side: current_side)
    end
  end

  def shell_search_settings(query)
    return [] unless current_side == "admin" && query.length >= ShellSearch::MIN_LENGTH

    [ [ "Account settings", edit_ace_registration_path ], [ "Your profile", edit_profile_path ],
      [ "Admin overview", admin_path ], [ "People", admin_people_path ], [ "Sports data", admin_catalog_records_path ],
      [ "Content catalog", admin_content_catalog_path ], [ "Figure claims", admin_figure_claims_path ], [ "Moderation oversight", admin_moderation_oversight_path ] ].select { |name, _path| name.downcase.include?(query.downcase) }
  end
end
