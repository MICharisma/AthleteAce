module FilterLoader
  extend ActiveSupport::Concern
  
  def load_current_filters
    result = {}
    
    filterable_associations.each do |association|
      param_key = "#{association}_id"
      next unless params[param_key].present?
      
      model_class = association.to_s.singularize.classify.constantize
      filter_object = model_class.find_by id: params[param_key]
      
      if filter_object
        instance_variable_set "@#{association}", filter_object
        result[association] = filter_object
      end
    end
    
    @current_filters = result
  end
  
  def load_filter_options
    @filter_options = {}
    filterable_associations.each do |association|
      @filter_options[association] = association.to_s.classify.constantize.all
    end

    @filter_options
  end
  
  def build_filtered_breadcrumb(resource, filters = {})
    return [] if filters.empty? && !resource
    
    breadcrumbs = []
    resource_name = resource.class.name.underscore

    sort_filters_by_hierarchy(filters).each do |filter_key, filter_obj|
      breadcrumbs << {
        label: filter_obj.name,
        path: polymorphic_path(filter_obj),
        type: filter_key.to_s.humanize
      }
    end

    breadcrumbs << {
      label: resource.name,
      path: request.path,
      type: resource_name.humanize,
      current: true
    }
    
    breadcrumbs
  end
  
  private
  
  def sort_filters_by_hierarchy(filters)
    return [] if filters.empty?
    
    hierarchy = [
      :sport,
      :league,
      :conference,
      :division,
      :team,
      :country,
      :state,
      :city,
      :stadium,
      :player
    ]
    
    filters.to_a.sort do |(key_a, _), (key_b, _)|
      pos_a = hierarchy.index(key_a.to_sym) || 999
      pos_b = hierarchy.index(key_b.to_sym) || 999
      pos_a <=> pos_b
    end
  end
end
