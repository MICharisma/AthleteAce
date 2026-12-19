output_buffer << Phlex::HTML.render_in(self) do |html|
  your_rating = current_ace&.rating_for(record, spectrum)
  summary = record.ratings_on(spectrum).pick(Arel.sql("COUNT(*)"), Arel.sql("AVG(value)"))
  count, average = summary
  average = average&.to_f
  row_id = rating_row_id record, spectrum
  saved = local_assigns.fetch :saved, false
  dimension = spectrum.rating_dimension
  html.div(id: row_id, class: "rating-slider-instance", style: "--rating-position: #{dimension.position(your_rating&.value || 0) * 100}%", data: { spectrum_id: spectrum.id, rated: your_rating.present?.to_s, dimension: dimension.to_h.to_json }) do
    html.div(class: "slider-header") do
      html.label(for: "#{row_id}_input", class: "slider-label") { spectrum.name }
      html.div(class: "slider-score") do
        if ace_signed_in? && !your_rating
          html.button(type: "button", class: "rate-neutral", data: { action: "rating-slider#rateNeutral" }) { "Rate neutral" }
        end
        html.span(class: "slider-value") { formatted_rating(your_rating&.value) }
      end
    end
    html.div(class: "slider-track") do
      if average
        html.div(class: "average-track", aria: { hidden: "true" }) do
          html.span(class: "average-marker", style: "left: #{(average - dimension.minimum) * 100 / (dimension.maximum - dimension.minimum)}%", title: "Aces average #{formatted_rating average}")
        end
      end
      html.input(type: "range", id: "#{row_id}_input", min: dimension.minimum, max: dimension.maximum, step: 1,
        value: your_rating&.value || 0, disabled: !ace_signed_in?, class: "rating-slider-input",
        title: t(".endpoints", low: spectrum.low_label, high: spectrum.high_label),
        aria: { describedby: "#{row_id}_summary", keyshortcuts: "Shift+ArrowLeft Shift+ArrowRight Shift+ArrowUp Shift+ArrowDown" }, data: {
          rating_slider_target: "slider", rating_slider_spectrum_id_param: spectrum.id,
          rating_slider_url: polymorphic_path([record, :ratings]),
          action: "input->rating-slider#updateValue change->rating-slider#submitRating keydown->rating-slider#adjustWithKeyboard pointerdown->rating-slider#startDrag lostpointercapture->rating-slider#cancelDrag"
        })
      if ace_signed_in?
        html.div(class: "rating-handle-track") do
          html.span(class: "rating-drag-handle", aria: { hidden: "true" }, data: {
              action: "pointerdown->rating-slider#startDrag"
            })
        end
      end
      unless ace_signed_in?
        html.button(type: "button", class: "rating-sign-in-trigger",
          aria: { label: "Sign in to rate #{spectrum.name}", describedby: "#{row_id}_status" },
          data: { action: "rating-slider#promptSignIn" })
      end
    end
    html.div(id: "#{row_id}_summary", class: "rating-summary") do
      if average
        html.span(class: "rating-average") do
          html.span(class: "average-key", aria: { hidden: "true" })
          html.span { "Aces average" }
          html.whitespace
          html.strong { formatted_rating(average) }
        end
        html.whitespace
        html.span(class: "rating-count") { pluralize(count, "rating") }
      else
        html.span { "No ratings yet" }
      end
    end
    html.div(id: "#{row_id}_status", class: "slider-status", role: "status", aria: { live: "polite" }) do
      html.span(class: "status-indicator", data: { rating_slider_target: "status" }) { saved ? "Saved" : "" }
      unless ace_signed_in?
        concat link_to "Sign in", new_ace_session_path, class: "rating-sign-in-link hidden"
      end
      html.button(type: "button", class: "rating-retry hidden", data: { action: "rating-slider#retry" }) { "Retry" }
    end
  end
end
