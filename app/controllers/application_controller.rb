class ApplicationController < ActionController::Base
  include Pagy::Method
  include ShellNavigation
  include AnalyticsTracking
  include ShoutOuts::ViewRecording
  allow_browser versions: :modern

  include SpectrumsHelper
  helper Engagements::EngagementsHelper
  helper ShoutOutsHelper

  before_action :configure_permitted_parameters, if: :devise_controller?
  before_action :reject_suspended_account, unless: :devise_controller?
  before_action :require_ace_identity, unless: :devise_controller?
  after_action :store_browsing_location, unless: :devise_controller?

  helper_method :admin_signed_in?, :can_manage?
  rescue_from ActiveRecord::StaleObjectError do
    render plain: "This content changed while you were editing. Reload and try again.", status: :conflict
  end
  rescue_from Ace::AccountSuspended, with: :end_suspended_session
  rescue_from Ace::PostingMuted do |error|
    response.headers["Cache-Control"] = "private, no-store"
    @posting_mute = error.mute
    respond_to do |format|
      format.html { render "posting_statuses/blocked", status: :forbidden }
      format.json { render json: { error: error.message, ends_at: error.mute.ends_at.utc.iso8601 }, status: :forbidden }
    end
  end

  MAX_PER_PAGE = 100
  MAX_RETURN_PATH_BYTES = 2048

  protected

  def reject_suspended_account
    end_suspended_session if current_ace&.suspended?
  end

  def end_suspended_session
    sign_out :ace
    redirect_to new_ace_session_path, status: :see_other, alert: "Your account is suspended. Contact support for help."
  end

  def require_posting_access!
    current_ace.ensure_posting_access!
  end

  def store_browsing_location
    return if ace_signed_in? || !request.get? || !request.format.html?
    return if request.xhr? || turbo_frame_request? || !response.successful?
    return unless response.media_type == "text/html"
    return unless returnable_path?

    store_location_for :ace, request.fullpath
  end

  def returnable_path?
    request.fullpath.bytesize <= MAX_RETURN_PATH_BYTES
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [ :username, :display_name, :avatar_color ])
    devise_parameter_sanitizer.permit(:account_update, keys: [])
  end

  def require_ace_identity
    return unless current_ace && current_ace.username.blank?

    session[:profile_return_to] ||= request.fullpath if request.get? && request.format.html? && !request.xhr? && !turbo_frame_request? && returnable_path?
    redirect_to edit_profile_path, status: :see_other
  end

  def per_page(default = Pagy::OPTIONS[:limit])
    requested = params[:per_page].to_i
    requested.positive? ? [ requested, MAX_PER_PAGE ].min : default
  end

  def admin_signed_in?
    ace_signed_in? && current_ace.admin?
  end

  def can_manage?(record)
    admin_signed_in? || (ace_signed_in? && record.respond_to?(:created_by) && record.created_by == current_ace)
  end

  def require_admin!
    deny_access "Only admins can do that." unless admin_signed_in?
  end

  def require_manager!(record)
    deny_access "Only its creator or an admin can do that." unless can_manage?(record)
  end

  def deny_access(message)
    if request.format.json?
      head :forbidden
    else
      redirect_back fallback_location: root_path, status: :see_other, alert: message
    end
  end
end
