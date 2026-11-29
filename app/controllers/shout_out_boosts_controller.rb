class ShoutOutBoostsController < ApplicationController
  before_action :authenticate_ace!
  before_action :require_posting_access!

  def create
    post = current_ace.shout_outs.find(params[:shout_out_id])
    boost = ShoutOutBoost.purchase!(post: post, ace: current_ace, amount_cents: UsdAmount.parse(params[:amount]),
      request_key: params.expect(:request_key))
    redirect_to shout_out_path(post), status: :see_other,
      notice: "Boosted by #{helpers.number_to_currency(boost.amount_cents / 100.to_d)}. The new weight starts now."
  rescue ArgumentError => error
    redirect_to shout_out_path(post), status: :see_other, alert: error.message
  end
end
