class ShoutOutsController < ShoutOutSubmissionController
  HISTORY_FILTERS = {
    "all" => { label: "All", conditions: {} },
    "awaiting_payment" => { label: "Awaiting payment", conditions: { funding_status: "unfunded" } },
    "in_review" => { label: "In review", conditions: { moderation_status: "pending", funding_status: "reserved" } },
    "live" => { label: "Live", conditions: { moderation_status: "approved", funding_status: "spent" } },
    "rejected" => { label: "Rejected", conditions: { moderation_status: "rejected" } },
    "hidden" => { label: "Hidden", conditions: { moderation_status: "hidden" } }
  }.freeze

  def index
    @status = params[:status].presence || "all"
    return head :bad_request unless HISTORY_FILTERS.key?(@status)

    posts = current_ace.shout_outs
    @filters = HISTORY_FILTERS
    @counts = @filters.transform_values { |filter| posts.where(filter.fetch(:conditions)).count }
    @bid_totals = posts.group(:funding_status).sum(:bid_cents)
    @boost_total = current_ace.shout_out_boosts.sum("amount_cents - returned_cents")
    @pagy, @shout_outs = pagy(posts.where(@filters.fetch(@status).fetch(:conditions)).includes(:shout_out_boosts).newest_first)
  end

  def show
    @shout_out = current_ace.shout_outs.find(params[:id])
    @boosts = @shout_out.shout_out_boosts.includes(:booster).order(created_at: :desc)
    @available_cents = CreditAccount.for(current_ace).available_cents
    return unless @shout_out.funding_status == "refunded"

    decisions = @shout_out.moderation_decisions
    @author_feedback = decisions.where(to_status: %w[rejected hidden]).order(created_at: :desc, id: :desc).pick(:author_feedback)
    @audit_overturn = decisions.where(action: "overturn", revision: @shout_out.moderation_revision).where("from_status = to_status").exists?
  end

  def pay
    post = current_ace.shout_outs.find(params[:id])
    purchase = post.with_lock do
      raise ArgumentError, "This post is already funded." unless post.funding_status == "unfunded" && post.payment_method == "stripe"
      post.stripe_purchases.where(status: "pending").first || post.stripe_purchases.create!(ace: current_ace,
        amount_cents: post.bid_cents, request_key: SecureRandom.uuid)
    end
    redirect_to StripeCheckout.call(purchase: purchase, return_url: stripe_purchase_url(purchase)), allow_other_host: true, status: :see_other
  rescue ArgumentError, Stripe::StripeError => error
    redirect_to shout_out_path(post), status: :see_other, alert: error.is_a?(Stripe::StripeError) ? "Stripe checkout could not be opened. Try again." : error.message
  end
end
