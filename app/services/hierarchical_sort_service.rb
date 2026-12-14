class HierarchicalSortService
  SORT_STATES = %w[asc desc inactive].freeze
  RANDOM_STATES = %w[random shuffle inactive].freeze
  SQL_DIRECTIONS = %w[asc desc].freeze
  COUNTRY_JURISDICTION_JOIN = "LEFT OUTER JOIN countries ON countries.id = leagues.jurisdiction_id AND leagues.jurisdiction_type = 'Country'".freeze

  attr_reader :sort_params, :max_levels
  
  def initialize(sort_params = [], max_levels = 3)
    @sort_params = parse_sort_params(sort_params)
    @max_levels = max_levels
  end
  
  def parse_sort_params(params)
    case params
    when String
      params.split(',').map { |p| parse_single_sort(p.strip) }.compact
    when Array
      params.map { |p| parse_single_sort(p) }.compact
    when Hash
      params.map { |attr, dir| { attribute: attr.to_s, direction: dir.to_s } }
    else
      []
    end
  end
  
  def parse_single_sort(param)
    case param
    when Hash
      { attribute: param[:attribute] || param['attribute'], direction: param[:direction] || param['direction'] }
    when String
      parts = param.split
      attribute = parts[0]
      
      if %w[random shuffle].include?(attribute) && parts.length == 1
        direction = attribute
      else
        direction = parts[1] || 'asc'
      end
      
      { attribute: attribute, direction: direction } if attribute
    else
      nil
    end
  end
  
  def toggle_sort(attribute)
    new_params = sort_params.dup
    existing_index = find_sort_index(attribute)
    
    if existing_index
      current_sort = new_params[existing_index]
      new_direction = next_sort_state(current_sort[:direction], attribute)
      
      if new_direction == 'inactive'
        new_params.delete_at(existing_index)
      else
        new_params[existing_index][:direction] = new_direction
      end
    else
      if new_params.length >= max_levels
        new_params.pop
      end
      new_params.push({ attribute: attribute.to_s, direction: first_sort_state(attribute) })
    end
    
    HierarchicalSortService.new(new_params, max_levels)
  end
  
  def next_sort_state(current_direction, attribute)
    states = sort_states_for_attribute(attribute)
    current_index = states.index(current_direction) || -1
    states[(current_index + 1) % states.length]
  end
  
  def first_sort_state(attribute)
    sort_states_for_attribute(attribute).first
  end
  
  def sort_states_for_attribute(attribute)
    if random_attribute?(attribute)
      RANDOM_STATES
    else
      SORT_STATES
    end
  end
  
  def random_attribute?(attribute)
    %w[random shuffle].include?(attribute.to_s)
  end
  
  def find_sort_index(attribute)
    sort_params.find_index { |p| p[:attribute] == attribute.to_s }
  end
  
  def direction_for(attribute)
    sort = sort_params.find { |p| p[:attribute] == attribute.to_s }
    sort ? sort[:direction] : 'inactive'
  end
  
  def sorting?(attribute)
    direction_for(attribute) != 'inactive'
  end
  
  def priority_for(attribute)
    index = find_sort_index(attribute)
    index ? index + 1 : nil
  end
  
  def to_ransack_sorts
    sort_params.filter_map do |sort|
      next if sort[:direction] == 'inactive'
      next if random_attribute?(sort[:attribute])
      
      "#{sort[:attribute]} #{sort[:direction]}"
    end
  end
  
  def random_active?
    sort_params.any? { |p| random_attribute?(p[:attribute]) && p[:direction] != 'inactive' }
  end
  
  def random_mode
    random_sort = sort_params.find { |p| random_attribute?(p[:attribute]) && p[:direction] != 'inactive' }
    random_sort ? random_sort[:direction] : nil
  end

  def required_joins(context = nil)
    context ||= infer_table_context.to_sym
    
    sort_params
      .reject { |sort| sort[:direction] == 'inactive' || random_attribute?(sort[:attribute]) }
      .flat_map { |sort| 
        get_required_joins_for_attribute(sort[:attribute], context)
      }
      .uniq
  end
  
  def to_param
    return '' if sort_params.empty?
    
    sort_params.filter_map do |sort|
      next if sort[:direction] == 'inactive'
      "#{sort[:attribute]} #{sort[:direction]}"
    end.join(',')
  end
  
  def self.from_params(params, max_levels = 3)
    sort_string = params[:sort] || params['sort'] || ''
    new(sort_string, max_levels)
  end
  
  def to_sql_order(context = nil)
    context = sortable_context(context)
    clauses = []

    sort_params.each do |sort|
      direction = sort[:direction].to_s.downcase
      next if direction == 'inactive'

      if random_attribute?(sort[:attribute])
        case direction
        when 'random'
          clauses << "MD5(CONCAT(#{primary_table_id(context)}, '#{time_based_seed}'))"
        when 'shuffle'
          clauses << "MD5(CONCAT(#{primary_table_id(context)}, '#{time_based_seed(1)}'))"
        end
      else
        next unless SQL_DIRECTIONS.include?(direction)
        column_reference = map_sort_attribute_to_column(sort[:attribute], context)
        clauses << "#{column_reference} #{direction.upcase}" if column_reference
      end
    end

    clauses.empty? ? nil : clauses.join(', ')
  end

  def map_sort_attribute_to_column(attribute, context = nil)
    context = sortable_context(context).to_sym

    legacy_mapping(attribute) || default_column_mapping(attribute, context)
  end

  private

  def get_required_joins_for_attribute(attribute, context)
    legacy_joins = legacy_joins_mapping[attribute.to_s]
    if legacy_joins.is_a?(Hash)
      legacy_joins[context] || []
    else
      legacy_joins || []
    end
  end

  def legacy_mapping(attribute)
    all_legacy_mappings[attribute.to_s]
  end

  def legacy_joins_mapping
    {
      'team_name' => { players: [:team], leagues: [] },
      'league_name' => { players: [team: :league], leagues: [] },
      'sport_name' => { players: [team: [league: :sport]], leagues: [:sport] },
      'position_name' => { players: [:positions], leagues: [] },
      'country_name' => { players: [], leagues: [COUNTRY_JURISDICTION_JOIN] },
      'alphabetical' => { players: [], leagues: [] },
      'first_name' => { players: [:figure], leagues: [] },
      'last_name' => { players: [:figure], leagues: [] },
      'random' => { players: [], leagues: [] },
      'shuffle' => { players: [], leagues: [] }
    }
  end

  def default_column_mapping(attribute, context)
    attribute = attribute.to_s
    table, column = if attribute.start_with?('league_')
      ['leagues', attribute.delete_prefix('league_')]
    elsif attribute.start_with?('player_')
      ['players', attribute.delete_prefix('player_')]
    else
      [context.to_s, attribute]
    end

    model = HIERARCHICAL_SORT_MODELS[table.to_sym]&.safe_constantize
    "#{table}.#{column}" if model&.column_names&.include?(column)
  end

  def sortable_context(context)
    context = context.to_s
    HIERARCHICAL_SORT_MODELS.key?(context.to_sym) ? context : infer_table_context
  end

  def infer_table_context
    league_keys = all_legacy_mappings.keys.select { |k| k.match?(/league|country|sport|alphabetical/) }
    player_keys = all_legacy_mappings.keys.select { |k| k.match?(/team|position|first_name|last_name/) }
    
    has_league_attrs = sort_params.any? { |p| league_keys.include?(p[:attribute]) }
    has_player_attrs = sort_params.any? { |p| player_keys.include?(p[:attribute]) }
    
    if has_league_attrs && !has_player_attrs
      'leagues'
    elsif has_player_attrs && !has_league_attrs  
      'players'
    else
      'leagues'
    end
  end

  def all_legacy_mappings
    {
      'team_name' => 'teams.mascot',
      'first_name' => 'figures.first_name',
      'last_name' => 'figures.last_name',
      'position_name' => 'positions.name',
      'league_name' => 'leagues.name',
      'alphabetical' => 'leagues.name',
      'country_name' => 'countries.name',
      'sport_name' => 'sports.name'
    }
  end
  
  def inspect
    "#<HierarchicalSortService sorts=#{sort_params} max_levels=#{max_levels}>"
  end
  
  def debug_info
    {
      sort_params: sort_params,
      max_levels: max_levels,
      param_count: sort_params.length,
      directions: sort_params.map { |p| "#{p[:attribute]}:#{p[:direction]}" },
      url_param: to_param,
      random_active: random_active?
    }
  end

  private

  def time_based_seed(offset = 0)
    seed = Time.current.yday * 24 + Time.current.hour + offset
    seed.to_f / 10000
  end

  def primary_table_id(context)
    "#{context}.id"
  end
end