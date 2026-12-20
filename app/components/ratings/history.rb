# frozen_string_literal: true

class Ratings::History < ApplicationComponent
  def initialize(ratings, on_spectrum: false)
    @ratings = ratings
    @on_spectrum = on_spectrum
  end

  def view_template
    div(class: "rating-history", data: { controller: "rating-history", action: "turbo:frame-load->rating-history#editorLoaded" }) do
      p(id: "rating-history-status", role: "status", tabindex: -1, data: { rating_history_target: "status" })
      ul(id: "rating-history-items") do
        @ratings.each { |rating| render Ratings::HistoryEntry.new(rating, on_spectrum: @on_spectrum) }
      end
      yield if block_given?
    end
  end
end
