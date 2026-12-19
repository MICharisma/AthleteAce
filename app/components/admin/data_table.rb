class Admin::DataTable < ApplicationComponent
  def initialize(*headings, scope: nil, responsive: false)
    @headings = headings
    @scope = scope
    @responsive = responsive
  end

  def view_template
    div(class: @responsive ? "data-table data-table--responsive" : "data-table") do
      table do
        thead { tr { @headings.each { |heading| th(scope: @scope) { heading } } } }
        tbody { yield }
      end
    end
  end
end
