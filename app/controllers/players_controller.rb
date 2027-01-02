class PlayersController < ApplicationController
  include Filterable
  include FilterLoader
  before_action :set_player, only: %i[ show ]
  
  def index
    load_current_filters
    
    base_query = apply_filter(:players).unhidden(current_ace)
    
    @sort_service = HierarchicalSortService.from_params(params)
    
    required_joins = @sort_service.required_joins(:players)
    if required_joins.any?
      base_query = base_query.joins(required_joins)
    end
    
    logos = HasLogos::DISPLAY_LOGOS
    base_query = base_query.preload(
      :sport,
      figure: { primary_portrait: { file_attachment: :blob } },
      captures: { shot: { image_attachment: :blob } },
      team: [:current_organization, logos, { league: [:sport, logos] }]
    )
    base_query = base_query.preload(figure: :main_character_names) if MainCharacterNames.enabled?
    
    sql_order = @sort_service.to_sql_order(:players)
    
    if sql_order
      @players = base_query.order(Arel.sql(sql_order))
    else
      @players = base_query.joins(:figure).merge(Figure.order(:first_name)).order(:id)
    end
    
    set_current_spectrum_id params[:spectrum_id] if params[:spectrum_id].present?
    
    load_filter_options
    
    @pagy, @players = pagy(@players, limit: per_page(20))
    @engagement_summary = Engagements::Summary.new(@players, current_ace)
  end

  def show
    load_current_filters
    @filtered_breadcrumb = build_filtered_breadcrumb @player, @current_filters
    @seasons = Season.where(id: @player.campaigns.select(:season_id)).includes(:year, :league).newest_first
    @other_names = @player.other_names
    @games_count = @player.appearances.count
    @weekly_shout_out_count = ShoutOutLeaderboard.new.posts_for(@player.id).count
    seed = session[:shout_out_feed_seed] ||= SecureRandom.hex(16)
    @shout_outs = ShoutOutFeed.ranked(ShoutOut.live.placed_in(:player, @player.id), seed: seed).for_cards.limit(3)
    record_shout_out_views @shout_outs
    response.headers["Cache-Control"] = "private, no-store"

    if ace_signed_in?
      attempts = current_ace.game_attempts.where subject_entity: @player
      seen = attempts.count
      right = attempts.correct.count
      last_miss = attempts.missed.maximum :created_at
      @memory_stats = {
        seen: seen,
        accuracy: seen.positive? ? "#{(right.fdiv(seen) * 100).round}%" : "—",
        quests: current_ace.goals.with_approved_quest.joins(:goal_achievements).where("goal_achievements.required_player_ids @> ?::jsonb", [ @player.id ].to_json).distinct.count,
        last_miss: last_miss ? last_miss.in_time_zone(current_ace.play_time_zone).to_date.strftime("%b %-d, %Y") : "—"
      }
    end
  end

  private
    def set_player
      @player = Player.find(params.expect(:id))
    end
end
