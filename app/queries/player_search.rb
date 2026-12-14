# frozen_string_literal: true

class PlayerSearch
  DEFAULT_SAMPLE_SIZE = 50

  def initialize(params, scope: Player.all)
    @params = params.symbolize_keys
    @scope  = scope
  end

  def call
    query = @scope
    query = query.where(team_id: @params[:team_ids])     if @params[:team_ids].present? && @params[:team_id].blank?
    query = query.where(team_id: @params[:team_id])      if @params[:team_id].present?
    
    query = query.joins(:team).where(teams: { league_id: @params[:league_id] }) if @params[:league_id].present?
    query = query.joins(:team, :league).where(leagues: { sport_id:  @params[:sport_id]  }) if @params[:sport_id].present?

    query.sampled(DEFAULT_SAMPLE_SIZE)
  end
end
