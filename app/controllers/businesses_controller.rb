class BusinessesController < ApplicationController
  include FigureConnectionBrowsing

  def index
    @predicate = params[:predicate].presence_in(FigureBusinessRelationship::PREDICATES)
    @people_counts = FigureBusinessRelationship.published.with_predicate(@predicate).group(:business_id).distinct.count(:figure_id)
    @pagy, @businesses = pagy(Business.where(id: @people_counts.keys).by_name, limit: 25)
  end

  def show
    @business = Business.find(params.expect(:id))
    @predicate = params[:predicate].presence_in(FigureBusinessRelationship::PREDICATES)
    group_by_person @business.figure_business_relationships.published.in_period(period_filter).with_predicate(@predicate)
      .includes(:business, attestations: :author).by_recency
  end
end
