class ShoutOutReportsController < ShoutOuts::BaseController
  before_action :authenticate_shout_out_account!
  before_action { response.headers["Cache-Control"] = "private, no-store" }
  before_action :set_post

  def new
    @report = @post.shout_out_reports.find_by(reporter: shout_out_account) || @post.shout_out_reports.new
  end

  def create
    @post.with_lock do
      raise ActiveRecord::RecordNotFound unless @post.approved? && @post.funding_status == "spent"
      @report = @post.shout_out_reports.find_by(reporter: shout_out_account)
      @report ||= @post.shout_out_reports.create!(params.expect(shout_out_report: [ :reason, :note ]).merge(reporter: shout_out_account))
    end
    redirect_to feed_path, status: :see_other, notice: "Report received. A reviewer will look at it."
  rescue ActiveRecord::RecordInvalid => error
    @report = error.record
    render :new, status: :unprocessable_content
  end

  private

  def set_post
    @post = ShoutOut.approved.where(funding_status: "spent").find(params[:shout_out_id])
  end
end
