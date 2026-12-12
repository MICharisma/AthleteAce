# frozen_string_literal: true

class EscalationsController < ApplicationController
  RESOLUTION_LABELS = {
    "no_change" => "Close without changes",
    "approve" => "Approve",
    "reject" => "Reject",
    "hide" => "Hide",
    "reopen" => "Reopen for review",
    "overturn" => "Formal overturn"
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
    @escalation = MixingBoard::Escalation.visible_to(current_ace)
      .includes(:requested_by, :resolved_by, resolution_decision: { supersedes_decision: :actor })
      .find(params[:id])
    @subject = @escalation.subject
    @own_report = @subject.is_a?(ShoutOut) && @subject.shout_out_reports.open.where(reporter_id: current_ace.id).exists?
    @can_resolve = MixingBoard::ActorIdentity.authorize_adapter!.can_resolve_escalation?(current_ace, @escalation.subject) && @escalation.requested_by_id != current_ace.id && !@own_report && !@escalation.resolved_at?
    @current_content = @escalation.current_content?
    @resolutions = { "no_change" => RESOLUTION_LABELS.fetch("no_change") }
    if @current_content
      actions = case @subject.moderation_status
      when "pending" then %w[approve reject]
      when "approved" then %w[hide]
      else @subject.is_a?(ShoutOut) && @subject.funding_status == "refunded" ? [] : %w[reopen]
      end
      @resolutions.merge!(RESOLUTION_LABELS.slice(*actions))
      @overturn_target = Moderation::Overturn.target_decision_for(@subject, revision: @escalation.revision)
      @overturn_outcomes = @overturn_target ? Moderation::Overturn.outcome_options_for(@subject, @overturn_target) : {}
      if @overturn_target.present? && @overturn_outcomes.any? && @overturn_target.actor_id != current_ace.id
        @resolutions.merge!(@overturn_outcomes.transform_keys { |key| "overturn:#{key}" }.transform_values { |opt| opt[:label] })
      end
    end
  end

  def update
    escalation = MixingBoard::Escalation.visible_to(current_ace).find(params[:id])
    raw_resolution = params[:resolution].to_s
    lock_version = Integer(params.expect(:version).to_s, 10)

    if raw_resolution.start_with?("overturn:")
      outcome = raw_resolution.delete_prefix("overturn:")
      target = nil
      spec = nil
      if !escalation.resolved_at? && escalation.current_content?
        target = Moderation::Overturn.target_decision_for(escalation.subject, revision: escalation.revision)
        spec = target ? Moderation::Overturn.outcome_options_for(escalation.subject, target)[outcome] : nil
        raise ArgumentError, "Choose a valid overturn outcome for this submission." if target && spec.nil?
      end

      MixingBoard::ResolveEscalation.call(
        escalation: escalation,
        actor: current_ace,
        resolution: "overturn",
        internal_reason: params[:reason],
        lock_version: lock_version,
        target_decision: target,
        overturn_to_status: spec&.dig(:to_status),
        preserve_status: spec&.dig(:preserve_status) || false
      )
    else
      MixingBoard::ResolveEscalation.call(
        escalation: escalation,
        actor: current_ace,
        resolution: raw_resolution,
        internal_reason: params[:reason],
        lock_version: lock_version
      )
    end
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
