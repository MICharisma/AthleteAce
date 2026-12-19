class ApplicationComponent < Phlex::HTML
  include Phlex::Rails::Helpers::Routes
  include Phlex::Rails::Helpers::LinkTo
  include Phlex::Rails::Helpers::ButtonTo
  include Phlex::Rails::Helpers::Translate
  include Phlex::Rails::Helpers::Pluralize

  register_output_helper :icon
  register_value_helper :number_to_currency

  private

  def usd(cents)
    number_to_currency cents / 100.to_d
  end

  def pagination(pagy)
    raw safe(pagy.series_nav) if pagy.pages > 1
  end
end
