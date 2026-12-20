class DivisionsController < ApplicationController
  include Filterable
  include FilterLoader
  before_action :set_division, only: %i[ show ]

  def index
    load_current_filters
    
    base_query = apply_filter :divisions
    
    @sort_service = HierarchicalSortService.from_params(params)
    
    required_joins = @sort_service.required_joins(:divisions)
    if required_joins.any?
      base_query = base_query.left_joins(required_joins)
    end
    
    base_query = base_query.preload(HasLogos::DISPLAY_LOGOS, conference: HasLogos::DISPLAY_LOGOS, league: HasLogos::DISPLAY_LOGOS)
    
    sql_order = @sort_service.to_sql_order(:divisions)
    
    if sql_order
      @divisions = base_query.order(Arel.sql(sql_order))
    else
      @divisions = base_query.order(:name)
    end
    
    
    set_current_spectrum_id params[:spectrum_id] if params[:spectrum_id].present?
  end

  def show
    @teams = @division.teams
  end

  private
    def set_division
      @division = Division.find(params[:id])
    end
end
