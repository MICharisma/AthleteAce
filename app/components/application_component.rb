class ApplicationComponent < Phlex::HTML
  include Phlex::Rails::Helpers::Routes
  include Phlex::Rails::Helpers::LinkTo
  include Phlex::Rails::Helpers::ButtonTo
  include Phlex::Rails::Helpers::Translate
  include Phlex::Rails::Helpers::Pluralize

  register_output_helper :icon
  register_value_helper :main_app
  register_value_helper :number_to_currency

  # The host layout also renders inside Playbooks and Saved. Use the host route
  # set for its links so Rails doesn't prepend the engine's mount point.
  def url_options
    main_app.url_options
  end

  private

  def usd(cents)
    number_to_currency cents / 100.to_d
  end

  def frame_messages
    return unless view_context.turbo_frame_request?

    p(class: "flash-notice", role: "status") { view_context.notice } if view_context.notice
    p(class: "flash-alert", role: "alert") { view_context.alert } if view_context.alert
  end

  def pagination(pagy)
    raw safe(pagy.series_nav) if pagy.pages > 1
  end
end
