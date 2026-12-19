# frozen_string_literal: true

class Ratings::History < ApplicationComponent
  register_value_helper :current_ace

  def initialize(ratings, on_spectrum: false)
    @ratings = ratings
    @on_spectrum = on_spectrum
  end

  def view_template
    div(class: @on_spectrum ? "bg-surface rounded-card overflow-hidden" : "bg-surface rounded-card overflow-hidden mb-6") do
      ul(class: "divide-y divide-line") { @ratings.each { |rating| row rating } }
    end
  end

  private

  def row(rating)
    li(class: "p-4 hover:bg-surface-2") do
      div(class: "flex flex-col sm:flex-row sm:items-center justify-between") do
        div(class: ("flex-1" unless @on_spectrum)) do
          if @on_spectrum
            div(class: "font-medium") { render Ratings::Target.new(rating.rated) }
          else
            target_and_date rating
          end
          score rating
          if (note = rating.notes_for(current_ace)).present?
            div(class: "mt-2 text-sm text-ink-2") { note }
          end
        end
        actions rating
      end
    end
  end

  def target_and_date(rating)
    div(class: "flex justify-between mb-2") do
      div do
        span(class: "font-medium") { render Ratings::Target.new(rating.rated) }
        whitespace
        span(class: "ml-2 text-sm text-ink-3") do
          plain "on "
          link_to rating.spectrum.name, spectrum_path(rating.spectrum), class: "text-accent-text hover:underline"
        end
      end
      span(class: "text-sm text-ink-3") { rating.created_at.strftime("%b %d, %Y") }
    end
  end

  def score(rating)
    div(class: "mt-2") do
      render Ratings::Meter.new(rating) do
        if @on_spectrum
          span { rating.value }
          whitespace
          span { "#{rating.percentage_value}%" }
        else
          span { rating.spectrum.low_label }
          whitespace
          span { rating.value }
          whitespace
          span { rating.spectrum.high_label }
        end
      end
    end
  end

  def actions(rating)
    div(class: @on_spectrum ? "mt-3 sm:mt-0 flex space-x-2" : "mt-3 sm:mt-0 sm:ml-4 flex space-x-2") do
      link_to "Edit", edit_rating_path(rating), class: "text-accent-text hover:text-ink"
      button_to "Delete", rating, method: :delete, class: "text-red-600 hover:text-red-800", data: { turbo_confirm: "Are you sure?" }
    end
  end
end
