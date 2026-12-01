class ShoutOutPermalinksController < ShoutOuts::BaseController
  before_action :private_shout_out_response

  def show
    @post = ShoutOut.live.for_cards.find(params[:id])
    record_shout_out_views [ @post ]
  end
end
