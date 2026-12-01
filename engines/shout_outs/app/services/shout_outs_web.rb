class ShoutOutsWeb
  def self.require_posting_access!(_controller)
  end

  def self.remember_entry(_controller, _path)
  end

  def self.quick_targets(_account)
    []
  end

  def self.visitor_token(controller)
    return if controller.request.headers["X-Sec-Purpose"] == "prefetch"

    controller.session[:shout_out_visitor_token] ||= SecureRandom.hex(16)
  end

  def self.header(view, title, &block)
    view.tag.header(view.safe_join([view.tag.h1(title), (view.capture(&block) if block)]))
  end

  def self.identity(view, account)
    view.tag.span(account.to_s)
  end

  def self.avatar(_view, _record)
  end

  def self.icon(_view, _name)
  end

  def self.palette(_view, _handler)
  end

  def self.target_search_label
    "Search recipients"
  end

  def self.empty_targets_message
    "No matching recipients."
  end

  def self.choose_target_label
    "Choose a recipient"
  end

  def self.submission_partial
    "shout_out_submission/bid"
  end

  def self.bid_cents(params)
    Integer(params.expect(:bid_cents).to_s, 10)
  end

  def self.boosts?
    false
  end
end
