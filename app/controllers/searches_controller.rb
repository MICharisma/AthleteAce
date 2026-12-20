class SearchesController < ApplicationController
  def index
    seed = session[:shout_out_feed_seed] ||= SecureRandom.hex(16)
    @search = ShellSearch.new(query: params[:q], side: current_side, ace: current_ace, seed: seed)
    response.headers["Cache-Control"] = "no-store"
    if turbo_frame_request_id == "shell-search-results"
      render Searches::Suggestions.new(@search), layout: false
    else
      @results = Searches::Results.new(@search)
      render @results, layout: false if request.xhr?
    end
  end
end
