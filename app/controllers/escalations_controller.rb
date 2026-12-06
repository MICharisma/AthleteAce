# frozen_string_literal: true

class EscalationsController < ApplicationController
  RESOLUTION_LABELS = {
    "no_change" => "Close without changes",
    "approve" => "Approve",
    "reject" => "Reject",
    "hide" => "Hide",
    "reopen" => "Reopen for review"
  }.freeze

  before_action :authenticate_ace!
  before_action :require_reviewer
  before_action { response.headers["Cache-Control"] = "private, no-store" }

  def index
    @status = params[:status].presence || "open"
    raise ActionController::BadRequest unless %w[open resolved].include?(@status)

    visible = MixingBoard::Escalation.visible_to(current_ace)
    @open_count = visible.open.count
    cases = @status == "open" ? visible.open.order(:created_at, :id) : visible.where.not(resolved_at: nil).order(resolved_at: :desc, id: :desc)
    @pagy, @escalations = pagy(cases.includes(:requested_by, :resolved_by), limit: 25)
  end

  def create
    model = { **Moderation::Policy::QUEUE_TYPES, "Ace" => Ace }[params[:subject_type]] || raise(ActiveRecord::RecordNotFound)
    subject = model.find(params.expect(:subject_id))
    if subject.is_a?(ShoutOut) && subject.funding_status == "unfunded"
      raise MixingBoard::Conflict, "Unfunded shout-outs cannot enter moderation."
    end

    escalation = MixingBoard::Escalate.call(
      subject: subject,
      actor: current_ace,
      reason: params[:reason],
      request_key: params.expect(:request_key),
      revision: params[:revision].present? ? Integer(params[:revision].to_s, 10) : nil,
      status: params[:captured_status],
      subject_label: AthleteAceModerationAuthorizer.subject_label(subject)
    )
    redirect_to escalation_path(escalation), status: :see_other, notice: "Escalated to admin."
  rescue MixingBoard::Unauthorized => error
    render plain: error.message, status: :forbidden
  rescue MixingBoard::Conflict => error
    render plain: error.message, status: :conflict
  rescue ArgumentError, ActiveRecord::RecordInvalid => error
    render plain: error.message, status: :unprocessable_content
  end

  def show
    @escalation = MixingBoard::Escalation.visible_to(current_ace).includes(:requested_by, :resolved_by).find(params[:id])
    @subject = @escalation.subject
    @own_report = @subject.is_a?(ShoutOut) && @subject.shout_out_reports.open.where(reporter_id: current_ace.id).exists?
    @can_resolve = current_ace.admin? && @escalation.requested_by_id != current_ace.id && !@own_report && !@escalation.resolved_at?
    @current_content = @escalation.current_content?
    @resolutions = { "no_change" => RESOLUTION_LABELS.fetch("no_change") }
    if @current_content
      actions = case @subject.moderation_status
      when "pending" then %w[approve reject]
      when "approved" then %w[hide]
      else @subject.is_a?(ShoutOut) && @subject.funding_status == "refunded" ? [] : %w[reopen]
      end
      @resolutions.merge!(RESOLUTION_LABELS.slice(*actions))
    end
  end

  def update
    escalation = MixingBoard::Escalation.visible_to(current_ace).find(params[:id])

    MixingBoard::ResolveEscalation.call(
      escalation: escalation,
      actor: current_ace,
      resolution: params[:resolution],
      internal_reason: params[:reason],
      lock_version: Integer(params.expect(:version).to_s, 10)
    )
    redirect_to escalation_path(escalation), status: :see_other, notice: "Escalation resolved."
  rescue MixingBoard::Unauthorized => error
    render plain: error.message, status: :forbidden
  rescue MixingBoard::Conflict => error
    render plain: error.message, status: :conflict
  rescue ArgumentError, ActiveRecord::RecordInvalid => error
    render plain: error.message, status: :unprocessable_content
  end

  private

  def require_reviewer
    head :forbidden unless current_ace.can_moderate?
  end
end
