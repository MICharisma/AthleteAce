module ShoutOuts
  class BaseController < ShoutOuts.controller_class_name.constantize
    include Pagy::Method
    include ShoutOuts::ViewRecording
    helper ShoutOutsHelper, ShoutOutDraftsHelper
    helper_method :shout_out_account, :shout_out_web

    private

    def shout_out_web
      ShoutOuts.web_adapter.call
    end

    def shout_out_account
      shout_out_web.current_account(self)
    end

    def authenticate_shout_out_account!
      shout_out_web.authenticate!(self)
    end

    def require_shout_out_posting_access!
      shout_out_web.require_posting_access!(self)
    end

    def private_shout_out_response
      response.headers["Cache-Control"] = "private, no-store"
    end
  end
end
