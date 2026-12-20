class ProfilesController < ApplicationController
  skip_before_action :require_ace_identity
  before_action :authenticate_ace!

  def show
    return redirect_to edit_profile_path if current_ace.username.blank?

    @pagy, @follows = pagy(current_ace.follows.includes(:followable).order(created_at: :desc, id: :desc))
    redirect_to profile_path(page: (@pagy.last if @pagy.last > 1)) if @pagy.page > @pagy.last
  end

  def edit
    @ace = current_ace
  end

  def update
    @ace = current_ace
    permitted = profile_params
    if permitted.key?(:display_name) && permitted[:display_name] != @ace.display_name && permitted[:display_name].present?
      require_posting_access!
    end
    saved = @ace.with_lock do
      @ace.assign_attributes permitted
      @ace.save context: :profile
    end
    if saved
      redirect_to session.delete(:profile_return_to) || profile_path, status: :see_other, notice: "Profile saved."
    else
      render :edit, status: :unprocessable_content
    end
  rescue ActiveRecord::RecordNotUnique
    @ace.errors.add :username, :taken
    render :edit, status: :unprocessable_content
  end

  private

  def profile_params
    params.require(:ace).permit(:username, :display_name, :avatar_color, :time_zone)
  end
end
