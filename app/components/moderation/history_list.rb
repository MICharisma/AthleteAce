# frozen_string_literal: true

class Moderation::HistoryList < ApplicationComponent
  def initialize(records, empty: nil, pagy: nil)
    @records = records
    @empty = empty
    @pagy = pagy
  end

  def view_template
    p { @empty } if @empty && @records.empty?
    ol(class: "moderation-list") do
      @records.each do |record|
        li(class: "moderation-row") { div { yield record } }
      end
    end
    pagination @pagy if @pagy
  end
end
