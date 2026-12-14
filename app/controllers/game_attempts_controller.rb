class GameAttemptsController < ApplicationController
  before_action :authenticate_ace!
  
  def index
    scope = current_ace.game_attempts
    scope = scope.where(game_type: params[:game_type]) if params[:game_type].present?
    
    limit = params[:limit].present? ? params[:limit].to_i : 10
    limit = [limit, 50].min
    
    @game_attempts = scope.order(created_at: :desc).limit(limit)
    
    respond_to do |format|
      format.html { redirect_to strength_game_attempts_path(game_type: params[:game_type].presence) }
      format.json do
        render json: @game_attempts.as_json(include: {
          subject_entity: { methods: [:logo_url, :name] },
          target_entity: { methods: [:logo_url, :name] },
          chosen_entity: { methods: [:logo_url, :name] }
        })
      end
    end
  end

  def create
    @game_attempt = current_ace.game_attempts.build(game_attempt_params)
    @game_attempt.target_entity_type = GameAttempt::GAME_TYPES.dig(@game_attempt.game_type, 1)
    @game_attempt.target_entity = @game_attempt.expected_target_entity
    @game_attempt.is_correct = @game_attempt.chose_target?

    if @game_attempt.save
      Ahoy::Event.track "game_attempt_saved", user: current_ace, game_attempt_id: @game_attempt.id, game_type: @game_attempt.game_type
      render json: @game_attempt.as_json(include: {
        subject_entity: { methods: [:logo_url, :name] },
        target_entity: { methods: [:logo_url, :name] },
        chosen_entity: { methods: [:logo_url, :name] }
      }), status: :created
    else
      Rails.logger.error "Failed to save GameAttempt: #{@game_attempt.errors.full_messages.join(', ')}"
      render json: { errors: @game_attempt.errors.full_messages }, status: :unprocessable_content
    end
  end

  private

  def game_attempt_params
    params.require(:game_attempt).permit(
      :game_type,
      :subject_entity_id,
      :subject_entity_type,
      :chosen_entity_id,
      :chosen_entity_type,
      :time_elapsed_ms,
      options_presented: []
    )
  end
end
