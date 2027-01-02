class GamesController < ApplicationController
  def index
    @catalog = GameCatalog.new(**params.permit(:season_id, :team_id, :player_id).to_h.symbolize_keys)
    return unless @catalog.filtered?

    @view = params[:view] == "players" && !@catalog.player ? "players" : "games"
    @pagy, @records = pagy(@catalog.public_send(@view), limit: 50)
  end

  def show
    @contest = Game.find(params[:id])
    render "contests/show"
  end
end
