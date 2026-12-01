module ShoutOuts
  module ViewRecording
    private

    def record_shout_out_views(posts)
      adapter = ShoutOuts.web_adapter.call
      token = adapter.visitor_token(self)
      ShoutOutView.record!(posts, visitor_token: token, viewer: adapter.current_account(self)) if token.present?
    end
  end
end
