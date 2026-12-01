class FeedPostsController < ApplicationController
  def show
    @post = ShoutOut.live.for_cards.find(params[:id])
    record_shout_out_views [ @post ]
    @available_cents = CreditAccount.for(current_ace).available_cents if current_ace
    @boosts = current_ace ? @post.shout_out_boosts.where(ace: current_ace).includes(:ace).order(created_at: :desc) : ShoutOutBoost.none
    response.headers["Cache-Control"] = "private, no-store"
  end
end
