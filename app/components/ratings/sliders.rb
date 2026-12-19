# frozen_string_literal: true

class Ratings::Sliders < ApplicationComponent
  register_value_helper :current_ace

  def initialize(record, spectrums, saved: false)
    @record = record
    @spectrums = spectrums.to_a
    @saved = saved
  end

  def view_template
    if @spectrums.empty?
      p(class: "empty-state-message") { "Select a spectrum to see rating sliders." }
      return
    end

    ratings = @record.ratings_on(@spectrums)
    scores = current_ace ? ratings.where(ace: current_ace).pluck(:spectrum_id, :value).to_h : {}
    totals = ratings.group(:spectrum_id).pluck(:spectrum_id, Arel.sql("COUNT(*)"), Arel.sql("AVG(value)")).index_by(&:first)
    @spectrums.each do |spectrum|
      _, count, average = totals[spectrum.id]
      render Ratings::Slider.new(@record, spectrum, value: scores[spectrum.id], count: count, average: average&.to_f, saved: @saved)
    end
  end
end
