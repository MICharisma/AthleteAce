# frozen_string_literal: true

class Ratings::Sliders < ApplicationComponent
  register_value_helper :current_ace

  def initialize(record, spectrums, saved: false, summary: nil)
    @record = record
    @spectrums = spectrums.to_a
    @saved = saved
    @summary = summary
  end

  def view_template
    if @spectrums.empty?
      p(class: "empty-state-message") { "Select a spectrum to see rating sliders." }
      return
    end

    summary = @summary || Ratings::Summary.new([@record], ace: current_ace, catalog: @spectrums)
    scores = summary.scores_for(@record)
    totals = summary.totals_for(@record)
    @spectrums.each do |spectrum|
      total = totals[spectrum.id]
      render Ratings::Slider.new(@record, spectrum, value: scores[spectrum.id], count: total&.count, average: total&.average, saved: @saved)
    end
  end
end
