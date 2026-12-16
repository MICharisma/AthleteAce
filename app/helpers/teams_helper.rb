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
      data: { turbo: false }
    }

    link_to "Quiz Me", new_game_round_path("#{resource_type}_id": resource.id),
           default_options.merge(options)
  end

  def auto_submit_select(form, attribute, collection, label_text, include_blank: true, blank_text: nil)
    blank_text ||= "-- Select #{label_text} --"

    select_options = include_blank ? [ [ blank_text, nil ] ] : []
    select_options += collection

    tag.div do
      form.label(attribute, label_text, class: "form-field-label") +
      form.select(attribute,
                select_options,
                {},
                { class: "form-field-input",
                  onchange: "this.form.submit();" })
    end
  end

  def team_search_form(search)
    return tag.div("No search object available", class: "search-unavailable") if search.nil?

    search_form_for search, url: teams_path, html: { class: "search-form" } do |f|
      tag.div class: "search-form-container" do
        content = []

        content << tag.div(class: "basic-filters grid grid-cols-1 md:grid-cols-3 gap-4 mb-6") do
          basic_fields = []

          basic_fields << tag.div do
            f.label(:territory_or_mascot_cont, "Name contains", class: "form-field-label block mb-1") +
            f.search_field(:territory_or_mascot_cont, class: "form-field-input w-full p-2 border rounded")
          end

          basic_fields << tag.div do
            f.label(:stadium_city_name_cont, "City", class: "form-field-label block mb-1") +
            f.search_field(:stadium_city_name_cont, class: "form-field-input w-full p-2 border rounded")
          end

          basic_fields << tag.div do
            f.label(:league_name_cont, "League", class: "form-field-label block mb-1") +
            f.search_field(:league_name_cont, class: "form-field-input w-full p-2 border rounded")
          end

          safe_join basic_fields
        end

        content << tag.div(class: "advanced-filters-content") do
          adv_fields = []

          if defined?(@filter_options) && @filter_options.present?
            adv_grid = tag.div(class: "grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4") do
              grid_fields = []

              if @filter_options[:sports].present?
                sports = @filter_options[:sports].map { |s| [ s.name, s.id ] }
                grid_fields << auto_submit_select(f, :league_sport_id_eq, sports, "Sport")
              end

              if @filter_options[:leagues].present?
                leagues = @filter_options[:leagues].map { |l| [ l.name, l.id ] }
                grid_fields << auto_submit_select(f, :league_id_eq, leagues, "League")
              end
              if @filter_options[:conferences].present?
                conferences = @filter_options[:conferences].map { |c| [ c.name, c.id ] }
                grid_fields << auto_submit_select(f, :conference_id_eq, conferences, "Conference")
              end
              if @filter_options[:divisions].present?
                divisions = @filter_options[:divisions].map { |d| [ d.name, d.id ] }
                grid_fields << auto_submit_select(f, :division_id_eq, divisions, "Division")
              end
              if @filter_options[:states].present?
                states = @filter_options[:states].map { |s| [ s.name, s.id ] }
                grid_fields << auto_submit_select(f, :stadium_city_state_id_eq, states, "State")
              end
              if @filter_options[:cities].present?
                cities = @filter_options[:cities].map { |c| [ c.name, c.id ] }
                grid_fields << auto_submit_select(f, :stadium_city_id_eq, cities, "City")
              end
              if @filter_options[:stadiums].present?
                stadiums = @filter_options[:stadiums].map { |s| [ s.name, s.id ] }
                grid_fields << auto_submit_select(f, :stadium_id_eq, stadiums, "Stadium")
              end

              safe_join grid_fields
            end
            adv_fields << adv_grid
          else
            adv_fields << tag.div("No advanced filter options available", class: "text-gray-500 italic")
          end
          safe_join adv_fields
        end

        content << tag.div(class: "form-actions mt-4") do
          reset_btn = link_to "Reset", teams_path, class: "tool-button mr-2"
          submit_btn = f.submit "Apply Filters", class: "game-button cursor-pointer"
          reset_btn + submit_btn
        end
        safe_join content
      end
    end
  end

  def association_links(resource)
    return unless resource.present?

    model_name = resource.class.name.underscore.to_sym
    associations = FilterableAssociations.from model_name

    links = associations.map do |assoc|
      assoc = assoc.to_s.pluralize.to_sym
      count = resource.send(assoc).count
      next if count.zero?

      tag.div link_to(pluralize(count, assoc.to_s.singularize), [ resource, assoc ]),
              class: "association-to-collection #{assoc}", data: { entity: assoc.to_s.singularize }
    end.compact

    tag.div safe_join(links), class: "association-links #{model_name}"
  end

  private

  def validate_team_context_mode!(context)
    return if TEAM_NAME_CONTEXT_MODES.include?(context)

    raise ArgumentError, "Unknown team context mode: #{context.inspect}"
  end
end
