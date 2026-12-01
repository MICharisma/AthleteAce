class ShoutOutBoostsController < ApplicationController
  before_action :authenticate_ace!
  before_action :require_posting_access!, only: :create

  # A post that isn't live is visible only to its creator, so anyone else gets a 404 for it.
  def create
    post = ShoutOut.live.or(current_ace.shout_outs).find(params[:shout_out_id])
    boost = ShoutOutBoost.purchase!(post: post, booster: current_ace, amount_cents: UsdAmount.parse(params[:amount]),
      request_key: params.expect(:request_key))
    redirect_to boosts_path_for(post), status: :see_other,
      notice: "Boosted by #{helpers.number_to_currency(boost.amount_cents / 100.to_d)}. The new weight starts now."
  rescue ArgumentError => error
    redirect_to boosts_path_for(post), status: :see_other, alert: error.message
  end

  def destroy
    post = current_ace.shout_outs.find(params[:shout_out_id])
    boost = post.shout_out_boosts.find(params[:id]).cancel!
    redirect_to shout_out_path(post), status: :see_other,
      notice: "Boost cancelled. #{helpers.number_to_currency(boost.returned_cents / 100.to_d)} went back to #{boost.booster.public_name}'s credit wallet."
  end

  private

  def boosts_path_for(post)
    post.created_by_id == current_ace.id ? shout_out_path(post) : feed_post_path(post, anchor: "boost")
  end
end
