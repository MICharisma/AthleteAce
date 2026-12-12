class ModerationController < ApplicationController
  before_action :authenticate_ace!
  before_action :require_reviewer
  before_action :require_admin, only: :overturn
  before_action :set_item, only: %i[show update compare edit_and_approve overturn]
  before_action :set_queue, only: %i[index show update compare bulk edit_and_approve overturn]
  helper_method :queue_context

  def index
    load_queue_items
  end

  def show
    if @item.is_a?(TierLists::Reviewable) || @item.is_a?(Rating)
      @previous_item, @next_item = @queue.neighbors(@item)
      @decisions = MixingBoard::Decision.where(subject: @item).includes(:actor).order(created_at: :desc).limit(20)
      @escalation = MixingBoard::Escalation.open.find_by(subject: @item)
      return render :submission
    end
    load_review_context
  end

  def update
    _, next_item = @queue.neighbors(@item) if params[:return_to] == "next"
    MixingBoard::Review.call(
      record: @item,
      actor: current_ace,
      action: params.require(:decision),
      revision: params.require(:revision).to_i,
      status: params.require(:status),
      internal_reason: params[:reason],
      author_feedback: params[:author_feedback].to_s.strip.presence
    )
    set_queue
    respond_to do |format|
      if params[:return_to] == "queue"
        format.turbo_stream do
          streams = [
            turbo_stream.remove(helpers.mixing_board_row_dom_id(@item)),
            turbo_stream.update("moderation-queue-summary", "#{helpers.pluralize(@queue.total, 'submission')} · #{@queue.status}")
          ]
          if @queue.total.zero?
            streams << turbo_stream.update(
              "moderation-queue-list",
              '<div class="mb-panel"><h2>Nothing waiting here.</h2><p class="mb-caption">Submissions with this status appear here when they need your attention.</p></div>'.html_safe
            )
          end
          render turbo_stream: streams
        end
      end
      format.html do
        if params[:return_to] == "next"
          target = next_item || @queue.items.first
          if target
            redirect_to moderation_item_path(type: target.class.name, id: target.id, **queue_context), status: :see_other, notice: "Approved. Showing next submission."
          else
            redirect_to moderation_path(**queue_context), status: :see_other, notice: "Approved. Queue is clear."
          end
        elsif params[:return_to] == "queue"
          redirect_to moderation_path(**queue_context), status: :see_other, notice: "Decision recorded."
        else
          redirect_to moderation_item_path(type: @item.class.name, id: @item.id, **queue_context), status: :see_other, notice: "Decision recorded."
        end
      end
    end
  rescue MixingBoard::Unauthorized => error
    render plain: error.message, status: :forbidden
  rescue MixingBoard::Conflict => error
    render plain: error.message, status: :conflict
  rescue ArgumentError => error
    render plain: error.message, status: :unprocessable_content
  end

  def bulk
    action = params[:decision].to_s
    result = MixingBoard::BulkReview.call(
      tokens: Array(params[:selected_items]),
      actor: current_ace,
      action: action,
      internal_reason: params[:reason],
      order_by: ->(entry, index, chosen_action) { [ chosen_action == "approve" && entry[:type] == "Highlight" ? 1 : 0, index ] }
    )
    flash_key = result.applied.any? ? :notice : :alert
    redirect_to moderation_path(**queue_context), status: :see_other, flash: { flash_key => bulk_result_message(action, result) }
  rescue MixingBoard::Unauthorized => error
    render plain: error.message, status: :forbidden
  rescue ArgumentError => error
    load_queue_items
    flash.now[:alert] = error.message
    render :index, status: :unprocessable_content
  end

  def edit_and_approve
    MixingBoard::EditAndApprove.call(
      record: @item,
      actor: current_ace,
      revision: params.require(:revision).to_i,
      status: params.require(:status),
      attributes: edit_and_approve_params,
      internal_reason: params[:reason]
    )
    redirect_to moderation_item_path(type: @item.class.name, id: @item.id, **queue_context),
      status: :see_other, notice: "Edits saved and submission approved."
  rescue MixingBoard::Unauthorized => error
    render plain: error.message, status: :forbidden
  rescue MixingBoard::Conflict => error
    render plain: error.message, status: :conflict
  rescue ArgumentError => error
    render plain: error.message, status: :unprocessable_content
  rescue ActiveRecord::RecordInvalid
    @edit_panel_open = true
    load_review_context
    render :show, status: :unprocessable_content
  end

  def overturn
    decision = Moderation::Overturn.call(
      subject: @item,
      actor: current_ace,
      revision: params.require(:revision).to_i,
      status: params.require(:status),
      target_decision_id: params.require(:target_decision_id),
      outcome: params.require(:outcome),
      internal_reason: params[:reason]
    )
    notice = if decision.from_status == decision.to_status
      "Formal overturn recorded. Credit remains refunded; the author can copy to a new draft."
    else
      "Formal overturn recorded."
    end
    redirect_to moderation_item_path(type: @item.class.name, id: @item.id, **queue_context), status: :see_other, notice: notice
  rescue MixingBoard::Unauthorized => error
    render plain: error.message, status: :forbidden
  rescue MixingBoard::Conflict => error
    render plain: error.message, status: :conflict
  rescue ArgumentError, ActionController::ParameterMissing => error
    render plain: error.message, status: :unprocessable_content
  end

  def compare
    DecisionModels::Compare.call(task: DecisionModels::Policies.content(state: @item.moderation_snapshot), subject: @item,
      comparison_key: params.require(:comparison_key), actor: current_ace)
    redirect_to moderation_item_path(type: @item.class.name, id: @item.id, **queue_context), status: :see_other,
      notice: "Comparison recorded. The submission status has not changed."
  rescue ArgumentError => error
    render plain: error.message, status: :conflict
  end

  def log
    response.headers["Cache-Control"] = "private, no-store"
    @log = Moderation::DecisionLog.new(from: params[:from], through: params[:through], type: params[:item_type],
      actor_id: params[:actor_id], action: params[:decision_action], reviews_only: params[:reviews_only])
    respond_to do |format|
      format.html do
        @actors = Ace.where(id: MixingBoard::Decision.where(actor_type: "Ace").select(:actor_id)).order(:username, :id)
        @pagy, @decisions = pagy(@log.records, limit: 25)
      end
      format.csv do
        send_data @log.csv, type: "text/csv", filename: "athleteace-decisions-#{@log.from}-#{@log.through}.csv"
      end
    end
  rescue ArgumentError => error
    render plain: error.message, status: :bad_request
  end

  private

  def load_queue_items
    @items = @queue.items
    item_types = @items.map { |item| item.class.name }.uniq
    @escalated_keys = if @items.any?
      MixingBoard::Escalation.open
        .where(subject_type: item_types, subject_id: @items.map(&:id))
        .pluck(:subject_type, :subject_id)
        .to_set
    else
      Set.new
    end
  end

  def load_review_context
    @previous_item, @next_item = @queue.neighbors(@item)
    @position = @queue.items.index(@item)
    @providers = DecisionModels::Client::CONFIG.keys.map { |provider| DecisionModels::Client.new(provider) }
    @evaluations = @item.decision_evaluations.order(created_at: :desc).limit(20)
    @decisions = @item.moderation_decisions.includes(:actor, supersedes_decision: :actor).order(created_at: :desc, id: :desc).limit(100)
    @escalation = MixingBoard::Escalation.open.visible_to(current_ace).find_by(subject: @item)
    @overturn_target = Moderation::Overturn.target_decision_for(@item)
    @overturn_outcomes = @overturn_target ? Moderation::Overturn.outcome_options_for(@item, @overturn_target) : {}
    @overturn_blocker = @overturn_target ? Moderation::Overturn.blocker_reason_for(subject: @item, target_decision: @overturn_target, actor: current_ace) : nil
  end

  def edit_and_approve_params
    fields = MixingBoard::EditAndApprove.editable_fields_for(@item)
    params.fetch(:proposal, ActionController::Parameters.new).permit(*fields).to_h
  end

  def bulk_result_message(action, result)
    verb = action == "approve" ? "approved" : "rejected"
    applied_count = result.applied.size
    skipped_count = result.skipped.size
    if applied_count.positive? && skipped_count.positive?
      reasons = result.skipped.first(3).map { |entry| "#{entry[:label]}: #{entry[:error]}" }.join("; ")
      "#{helpers.pluralize(applied_count, 'submission')} #{verb}; #{skipped_count} skipped (#{reasons})."
    elsif applied_count.positive?
      "#{helpers.pluralize(applied_count, 'submission')} #{verb}."
    else
      reasons = result.skipped.first(3).map { |entry| "#{entry[:label]}: #{entry[:error]}" }.join("; ")
      "No submissions were #{verb} (#{reasons})."
    end
  end

  def set_item
    model = Moderation::Policy::QUEUE_TYPES[params[:type]]
    if %w[show update].include?(action_name)
      registration = MixingBoard.configuration.subject_for(params[:type])
      model = registration.subject_class if registration&.queueable && (registration.status_column == :privacy || registration.class_name == "Rating")
    end
    raise ActiveRecord::RecordNotFound unless model

    @item = MixingBoard.configuration.review_scope(model).find(params[:id])
  end

  def set_queue
    status = params[:queue_status] || (params[:status] if action_name == "index")
    @queue = MixingBoard::Queue.page(actor: current_ace, status: status, type: params[:item_type], page: params[:page])
  end

  def queue_context
    { queue_status: @queue.status, item_type: @queue.type, page: @queue.page }
  end

  def require_reviewer
    return if current_ace.can_moderate?
    head :forbidden
  end

  def require_admin
    return if current_ace.admin?
    head :forbidden
  end
end
