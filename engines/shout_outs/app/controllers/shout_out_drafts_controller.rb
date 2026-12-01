class ShoutOutDraftsController < ShoutOuts::BaseController
  before_action :remember_entry, only: :new
  before_action :authenticate_shout_out_account!
  before_action :require_shout_out_posting_access!, only: %i[new edit create update]
  before_action :load_quick_targets, only: %i[new edit create update]
  before_action :private_shout_out_response
  before_action :set_draft, only: [ :edit, :update, :destroy ]

  def index
    @pagy, @drafts = pagy(ShoutOutDraft.where(author: shout_out_account).includes(target_links: :target).order(updated_at: :desc, id: :desc))
  end

  def new
    @draft = ShoutOutDraft.where(author: shout_out_account).new(target: selected_target(params))
  end

  def edit
  end

  def create
    @draft = ShoutOutDraft.where(author: shout_out_account).new(draft_attributes)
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
    @query = params[:q].to_s.strip.first(80)
    @groups = @query.length < 2 ? {} : shout_out_web.target_groups(@query, shout_out_account).reject { |_label, records| records.empty? }
  end

  private

  def remember_entry
    shout_out_web.remember_entry(self, new_shout_out_draft_path(params.permit(:target_type, :target_id)))
  end

  def set_draft
    @draft = ShoutOutDraft.where(author: shout_out_account).find(params[:id])
  end

  def load_quick_targets
    @quick_targets = shout_out_web.quick_targets(shout_out_account)
  end

  def selected_target(attributes)
    ShoutOuts::TargetHandler.resolve(attributes[:target_type], attributes[:target_id], viewer: shout_out_account)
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
