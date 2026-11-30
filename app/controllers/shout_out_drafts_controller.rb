class ShoutOutDraftsController < ApplicationController
  before_action :remember_entry, only: :new
  before_action :authenticate_ace!
  before_action :require_posting_access!, only: %i[new edit create update]
  before_action :load_engaged_players, only: %i[new edit create update]
  before_action :private_response
  before_action :set_draft, only: [ :edit, :update, :destroy ]

  def index
    @pagy, @drafts = pagy(current_ace.shout_out_drafts.includes(target_links: :target).order(updated_at: :desc, id: :desc))
  end

  def new
    @draft = current_ace.shout_out_drafts.new(target: selected_target(params))
  end

  def edit
  end

  def create
    @draft = current_ace.shout_out_drafts.new(draft_attributes)
    if @draft.save
      redirect_to edit_shout_out_draft_path(@draft), status: :see_other, notice: "Draft saved. Only you can see it."
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @draft.update(draft_attributes)
      redirect_to edit_shout_out_draft_path(@draft), status: :see_other, notice: "Draft saved. Only you can see it."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @draft.destroy!
    redirect_to shout_out_drafts_path, status: :see_other, notice: "Draft deleted."
  end

  def targets
    @search = ShellSearch.new(query: params[:q], side: "feed", ace: current_ace)
    @groups = @search.groups.slice("Players", "Teams")
    players = @groups.fetch("Players", []).select { |player| ShoutOuts::TargetHandler.for(player).selectable_by?(current_ace) }
    @groups["Players"] = players
    activations = Activation.where(player: players).joins(campaign: :season)
      .includes(:player, campaign: [:team, { season: :year }])
      .order("seasons.start_date DESC NULLS LAST", id: :asc).limit(ShellSearch::LIMIT)
    @groups[t("shout_out_drafts.targets.player_seasons")] = activations.to_a
    @groups.reject! { |_label, records| records.empty? }
  end

  private

  def remember_entry
    store_location_for :ace, new_shout_out_draft_path(params.permit(:target_type, :target_id)) unless current_ace
  end

  def private_response
    response.headers["Cache-Control"] = "private, no-store"
  end

  def set_draft
    @draft = current_ace.shout_out_drafts.find(params[:id])
  end

  def load_engaged_players
    engaged_player_ids = current_ace.engagements.where(engageable_type: "Player").where.not(kind: "hide").select(:engageable_id)
    @engaged_players = Player.visible_to(current_ace).where(id: engaged_player_ids).by_name.limit(8)
  end

  def selected_target(attributes)
    ShoutOuts::TargetHandler.resolve(attributes[:target_type], attributes[:target_id], viewer: current_ace)
  end

  def draft_attributes
    attributes = params.require(:shout_out_draft).permit(:message, :blast, :boom, :target_type, :target_id, :lock_version, target_keys: [])
    keys = attributes[:target_keys]
    targets = if keys
      keys.reject(&:blank?).uniq.map do |key|
        type, id = key.split(":", 2)
        selected_target(target_type: type, target_id: id)
      end
    else
      Array(selected_target(attributes))
    end
    attributes.slice(:message, :blast, :boom, :lock_version).merge(targets: targets)
  end
end
