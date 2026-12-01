class ShoutOutSubmissionController < ShoutOuts::BaseController
  before_action :authenticate_shout_out_account!
  before_action :require_shout_out_posting_access!, only: [:create, :copy_to_draft]
  before_action :private_shout_out_response

  def index
    @pagy, @shout_outs = pagy(owned_posts.order(created_at: :desc, id: :desc))
  end

  def show
    @shout_out = owned_posts.find(params[:id])
  end

  def copy_to_draft
    post = owned_posts.find(params[:id])
    draft = ShoutOutDraft.create!(author: shout_out_account, targets: post.targets, message: post.message)
    redirect_to edit_shout_out_draft_path(draft), status: :see_other,
      notice: "Copied to a new private draft. The original submission and its credit are unchanged."
  rescue ActiveRecord::RecordInvalid => error
    redirect_to shout_out_path(post), status: :see_other, alert: error.record.errors.full_messages.to_sentence
  end

  def create
    draft = ShoutOutDraft.where(author: shout_out_account).find(params.expect(:draft_id))
    post = ShoutOutSubmission.call(draft: draft, revision: Integer(params.expect(:draft_revision).to_s, 10),
      bid_cents: shout_out_web.bid_cents(params), payment_method: params[:payment_method])
    redirect_to shout_out_path(post), status: :see_other
  rescue ArgumentError, ActiveRecord::RecordInvalid => error
    redirect_to edit_shout_out_draft_path(draft), status: :see_other, alert: error.message
  end

  private

  def owned_posts
    ShoutOut.where(created_by: shout_out_account)
  end
end
