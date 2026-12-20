# frozen_string_literal: true

class Ratings::HistoryEntry < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID
  include Phlex::Rails::Helpers::TurboFrameTag
  register_value_helper :current_ace
  register_value_helper :rating_editor_id

  def initialize(rating, on_spectrum: false, saved: false)
    @rating = rating
    @on_spectrum = on_spectrum
    @saved = saved
  end

  def view_template
    own = @rating.ace_id == current_ace.id
    li(id: dom_id(@rating), class: "rating-history-entry", data: { rating_history_target: "entry" }) do
      div(class: "rating-history-summary") do
        summary_for @rating
        actions if own
      end
      turbo_frame_tag editor_id, class: "rating-editor" if own
    end
  end

  private

  def editor_id
    rating_editor_id @rating, on_spectrum: @on_spectrum
  end

  def summary_for(rating)
    div(class: "rating-history-details") do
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

  def actions
    div(class: "rating-history-actions") do
      link_to "Edit", edit_rating_path(@rating), autofocus: @saved,
        data: { turbo_frame: (editor_id unless @rating.archived?) }
      button_to "Delete", @rating, method: :delete,
        form: { data: { turbo_frame: editor_id, turbo_confirm: "Are you sure?", action: "turbo:submit-start->rating-history#deleting" } }
    end
  end
end
