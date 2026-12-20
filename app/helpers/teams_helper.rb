module TeamsHelper
  TEAM_NAME_CONTEXT_MODES = %i[auto always never].freeze

  def team_context_label(team, style: :full, include_sport: true, include_years: :auto, same_league_ambiguous_names: nil)
    return unless team

    pairs = if include_years == :auto && same_league_ambiguous_names.nil?
      @same_league_ambiguous_team_names ||= Team.same_league_ambiguous_names
    else
      same_league_ambiguous_names
    end
    team.context_label(style: style, include_sport: include_sport, include_years: include_years, same_league_ambiguous_names: pairs)
  end

  def team_name_ambiguous?(team, ambiguous_names: nil)
    return false unless team

    names = ambiguous_names.nil? ? (@ambiguous_team_names ||= Team.ambiguous_names) : ambiguous_names
    team.name_ambiguous?(names)
  end

  def team_display_name(team, context: :auto, ambiguous_names: nil, style: :full, include_sport: true, separator: " · ", include_years: :auto, same_league_ambiguous_names: nil)
    return "" unless team

    validate_team_context_mode!(context)
    pairs = if include_years == :auto && same_league_ambiguous_names.nil?
      @same_league_ambiguous_team_names ||= Team.same_league_ambiguous_names
    else
      same_league_ambiguous_names
    end
    case context
    when :always
      team.name_with_context(style: style, include_sport: include_sport, separator: separator, include_years: include_years, same_league_ambiguous_names: pairs)
    when :never
      team.name
    when :auto
      if team_name_ambiguous?(team, ambiguous_names: ambiguous_names)
        team.name_with_context(style: style, include_sport: include_sport, separator: separator, include_years: include_years, same_league_ambiguous_names: pairs)
      else
        team.name
      end
    end
  end

  def team_name_with_context(team, context: :auto, ambiguous_names: nil, style: :full, include_sport: true,
    include_years: :auto, same_league_ambiguous_names: nil,
    tag_name: :span, name_tag: :span, name_class: nil, context_class: "text-xs text-ink-3", separator: nil, **options)
    return "" unless team

    validate_team_context_mode!(context)
    show_context = context == :always || (context == :auto && team_name_ambiguous?(team, ambiguous_names: ambiguous_names))
    label = show_context ? team_context_label(team, style: style, include_sport: include_sport, include_years: include_years, same_league_ambiguous_names: same_league_ambiguous_names) : nil

    parts = [ tag.public_send(name_tag, team.name, class: name_class) ]
    if label.present?
      parts << tag.span(separator, class: context_class, aria: { hidden: true }) if separator.present?
      parts << tag.span(label, class: context_class)
    end

    tag.public_send(tag_name, safe_join(parts), **options)
  end
  def quiz_link(resource, options = {})
    return unless resource.present?

    resource_type = resource.class.name.underscore
    default_options = {
      class: "quiz-button game-button for-#{resource_type}",
      id: dom_id(resource, :quiz_link_for),
      data: { turbo_frame: "_top" }
    }

    link_to "Quiz Me", new_game_round_path("#{resource_type}_id": resource.id),
           default_options.merge(options)
  end

  private

  def validate_team_context_mode!(context)
    return if TEAM_NAME_CONTEXT_MODES.include?(context)

    raise ArgumentError, "Unknown team context mode: #{context.inspect}"
  end
end
