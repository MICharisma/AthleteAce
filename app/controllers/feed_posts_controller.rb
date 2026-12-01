class FeedPostsController < ShoutOutPermalinksController
  def show
    super
    @available_cents = CreditAccount.for(current_ace).available_cents if current_ace
    @boosts = current_ace ? @post.shout_out_boosts.where(booster: current_ace).includes(:booster).order(created_at: :desc) : ShoutOutBoost.none
  end
end
