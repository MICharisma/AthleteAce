class Admin::DataTable < ApplicationComponent
  def initialize(*headings)
    @headings = headings
  end

  def view_template
    div(class: "data-table") do
      table do
        thead { tr { @headings.each { |heading| th { heading } } } }
        tbody { yield }
      end
    end
  end
end
