class FollowsController < ApplicationController
  before_action :authenticate_ace!

  def create
    type = { "Team" => Team, "Player" => Player, "Quest" => Quest, "Achievement" => Achievement }[params[:followable_type]]
    raise ActiveRecord::RecordNotFound unless type

    scope = [ Quest, Achievement ].include?(type) ? type.visible_to(current_ace) : type
    record = scope.find(params[:followable_id])
    current_ace.follows.find_or_create_by!(followable: record)
    respond_with_button(record)
  end

  def destroy
    follow = current_ace.follows.find(params[:id])
    page = params.expect(:following_page).to_i if params.key?(:following_page)
    follow.destroy!
    if page
      redirect_to profile_path(page: (page if page > 1)), status: :see_other
    else
      respond_with_button(follow.followable, removed: follow)
    end
  end

  private

  def respond_with_button(record, removed: nil)
    respond_to do |format|
      format.html { redirect_to polymorphic_path(record), status: :see_other }
      format.turbo_stream do
        updates = [ turbo_stream.replace(helpers.dom_id(record, :follow),
          partial: "follows/button", locals: { record: record }) ]
        updates << turbo_stream.remove(helpers.dom_id(removed)) if removed
        render turbo_stream: updates
      end
    end
  end
end
