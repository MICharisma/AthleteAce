# frozen_string_literal: true

class Ratings::Slider < ApplicationComponent
  register_value_helper :ace_signed_in?
  register_value_helper :formatted_rating
  register_value_helper :polymorphic_path
  register_value_helper :rating_row_id

  def initialize(record, spectrum, value:, count:, average:, saved:)
    @record = record
    @spectrum = spectrum
    @dimension = spectrum.rating_dimension
    @value = value
    @count = count
    @average = average
    @saved = saved
  end

  def view_template
    @signed_in = ace_signed_in?
    @row_id = rating_row_id @record, @spectrum
    position = @dimension.position(@value || @dimension.neutral_value) * 100
    data = { spectrum_id: @spectrum.id, rated: @value.present?.to_s, dimension: @dimension.to_h.to_json }
    div(id: @row_id, class: "rating-slider-instance", style: "--rating-position: #{position}%", data: data) do
      score
      track
      averages
      status
    end
  end

  private

  def score
    div(class: "slider-header") do
      label(for: "#{@row_id}_input", class: "slider-label") { @spectrum.name }
      div(class: "slider-score") do
        if @signed_in && @value.nil?
          button(type: "button", class: "rate-neutral", data: { action: "rating-slider#rateNeutral" }) { "Rate neutral" }
        end
        span(class: "slider-value") { formatted_rating(@value) }
      end
    end
  end

  def track
    div(class: "slider-track") do
      average_marker if @average
      slider
      if @signed_in
        div(class: "rating-handle-track") do
          span(class: "rating-drag-handle", aria: { hidden: "true" }, data: { action: "pointerdown->rating-slider#startDrag" })
        end
      else
        button(type: "button", class: "rating-sign-in-trigger",
          aria: { label: "Sign in to rate #{@spectrum.name}", describedby: "#{@row_id}_status" },
          data: { action: "rating-slider#promptSignIn" })
      end
    end
  end

  def average_marker
    position = (@average - @dimension.minimum) * 100 / (@dimension.maximum - @dimension.minimum)
    div(class: "average-track", aria: { hidden: "true" }) do
      span(class: "average-marker", style: "left: #{position}%", title: "Aces average #{formatted_rating @average}")
    end
  end

  def slider
    input(type: "range", id: "#{@row_id}_input", min: @dimension.minimum, max: @dimension.maximum, step: @dimension.fine_step,
      value: @value || @dimension.neutral_value, disabled: !@signed_in, class: "rating-slider-input",
      title: t(".endpoints", low: @spectrum.low_label, high: @spectrum.high_label),
      aria: { describedby: "#{@row_id}_summary", keyshortcuts: "Shift+ArrowLeft Shift+ArrowRight Shift+ArrowUp Shift+ArrowDown" }, data: {
        rating_slider_target: "slider", rating_slider_spectrum_id_param: @spectrum.id,
        rating_slider_url: polymorphic_path([ @record, :ratings ]),
        action: "input->rating-slider#updateValue change->rating-slider#submitRating keydown->rating-slider#adjustWithKeyboard pointerdown->rating-slider#startDrag lostpointercapture->rating-slider#cancelDrag"
      })
  end

  def averages
    div(id: "#{@row_id}_summary", class: "rating-summary") do
      if @average
        span(class: "rating-average") do
          span(class: "average-key", aria: { hidden: "true" })
          span { "Aces average" }
          whitespace
          strong { formatted_rating(@average) }
        end
        whitespace
        span(class: "rating-count") { pluralize(@count, "rating") }
      else
        span { "No ratings yet" }
      end
    end
  end

  def status
    div(id: "#{@row_id}_status", class: "slider-status", role: "status", aria: { live: "polite" }) do
      span(class: "status-indicator", data: { rating_slider_target: "status" }) { @saved ? "Saved" : "" }
      unless @signed_in
        link_to "Sign in", new_ace_session_path, class: "rating-sign-in-link hidden"
      end
      button(type: "button", class: "rating-retry hidden", data: { action: "rating-slider#retry" }) { "Retry" }
    end
  end
end
