# frozen_string_literal: true

class Admin::ContestPage < Admin::Page
  register_value_helper :contest_display_name

  private

  def tab(label, url, current)
    link_to label, url, class: "tool-button", aria: { current: ("page" if current) }
  end

  def records_table(records, pagy, *headings, empty:)
    render Admin::DataTable.new(*headings) do
      records.each { |record| tr { yield record } }
    end
    section(class: "round-panel") { h2 { "No recorded #{empty}." } } if records.empty?
    pagination pagy
  end

  def entity_code(record)
    record.entity_code.presence || "No entity code"
  end
end
