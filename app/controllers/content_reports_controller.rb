# frozen_string_literal: true

class ContentReportsController < ApplicationController
  before_action :authenticate_ace!
  before_action :require_reviewer, only: %i[index update]

  def index
    response.headers["Cache-Control"] = "private, no-store"
    @entries = MixingBoard::ReportQueue.call(actor: current_ace)
  end

  def create
    reg = MixingBoard.subject_registration(params.require(:subject_type))
    raise MixingBoard::Unauthorized, "This content cannot be reported." unless reg.reportable

    subject = reg.subject_class.find(params.require(:subject_id))
    report = MixingBoard::Report.open.find_by(subject: subject, reporter: current_ace) ||
      MixingBoard::Report.create!(
        subject: subject,
        reporter: current_ace,
        reason: params.require(:reason),
        note: params[:note].presence
      )

    respond_to do |format|
      format.html { redirect_back fallback_location: root_path, notice: "Report received. A reviewer will look at it.", status: :see_other }
      format.json { render json: { report_id: report.id }, status: :created }
    end
  rescue MixingBoard::Unauthorized => error
    render_error(error.message, status: :forbidden)
  rescue MixingBoard::UnknownSubject, ActiveRecord::RecordInvalid, ArgumentError => error
    render_error(error.message, status: :unprocessable_content)
  end

  def update
    subject = MixingBoard.subject_class(params[:subject_type]).find(params[:id])
    decision = if subject.respond_to?(:moderation_status) && subject.respond_to?(:moderation_revision)
      MixingBoard::ResolveReports.call(
        subject: subject,
        actor: current_ace,
        action: params.require(:report_action),
        revision: params.require(:revision).to_i,
        last_report_id: params.require(:last_report_id),
        disposition: params[:disposition].presence,
        severity: params[:severity].presence,
        internal_reason: params.require(:internal_reason)
      )
    else
      resolve_unstatused_reports!(subject)
    end

    respond_to do |format|
      format.html { redirect_to moderate_content_reports_path, notice: "Reports resolved (#{decision.action}).", status: :see_other }
      format.json { render json: { decision_id: decision.id, action: decision.action }, status: :ok }
    end
  rescue MixingBoard::Conflict => error
    render_error(error.message, status: :conflict)
  rescue MixingBoard::Unauthorized => error
    render_error(error.message, status: :forbidden)
  rescue MixingBoard::UnknownSubject, ArgumentError => error
    render_error(error.message, status: :unprocessable_content)
  end

  private

  def require_reviewer
    head :forbidden unless current_ace&.can_moderate?
  end

  def resolve_unstatused_reports!(subject)
    action_str = params.require(:report_action).to_s
    raise ArgumentError, "Choose keep or hide." unless %w[keep hide].include?(action_str)

    reason_text = params.require(:internal_reason).to_s.strip
    raise ArgumentError, "Give a reason of at most 2000 characters." if reason_text.empty? || reason_text.length > 2000

    owner = AthleteAceModerationAuthorizer.owner_of(subject)
    raise MixingBoard::Unauthorized, "Another reviewer must decide your submission." if MixingBoard::ActorIdentity.same?(owner, current_ace)

    subject.with_lock(requires_new: true) do
      reports_scope = MixingBoard::Report.open.where(subject: subject)
      raise MixingBoard::Unauthorized, "Another reviewer must decide your report." if reports_scope.where(reporter: current_ace).exists?

      latest_id = reports_scope.order(created_at: :desc, id: :desc).pick(:id)
      raise MixingBoard::Conflict, "Reports changed. Reload before deciding." unless latest_id.present? && latest_id.to_s == params.require(:last_report_id).to_s

      now = Time.current
      resolution = action_str == "hide" ? "hidden" : "kept_live"
      disposition = action_str == "hide" ? "hide_policy" : "keep_report_good_faith"
      severity = action_str == "hide" ? "medium" : "none"
      open_reports = reports_scope.to_a

      decision = MixingBoard::Decision.create!(
        subject: subject,
        actor: current_ace,
        actor_kind: "human",
        decision_mode: "human",
        action: action_str,
        from_status: "approved",
        to_status: action_str == "hide" ? "hidden" : "approved",
        revision: 1,
        disposition: disposition,
        severity: severity,
        internal_reason: reason_text,
        snapshot: { "type" => subject.class.name, "id" => subject.id },
        created_at: now
      )

      MixingBoard::Report.where(id: open_reports.map(&:id)).update_all(
        resolution: resolution,
        resolution_decision_id: decision.id,
        resolved_by_type: "Ace",
        resolved_by_id: current_ace.id,
        resolved_at: now,
        updated_at: now
      )
      open_reports.each { |r| r.resolution = resolution }
      MixingBoard::Signals.emit_for_decision!(
        decision: decision,
        subject: subject,
        owner: action_str == "hide" ? owner : nil,
        open_reports: open_reports
      )
      decision
    end
  end

  def render_error(message, status:)
    respond_to do |format|
      format.html do
        if turbo_frame_request_id == "content-reports"
          redirect_to moderate_content_reports_path, alert: message, status: :see_other
        else
          redirect_back fallback_location: root_path, alert: message, status: :see_other
        end
      end
      format.json { render json: { error: message }, status: status }
    end
  end
end
