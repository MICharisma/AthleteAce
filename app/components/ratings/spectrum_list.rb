# frozen_string_literal: true

class Ratings::SpectrumList < ApplicationComponent
  register_output_helper :browse_empty

  def initialize(spectrums:, totals:, personal_counts:)
    @spectrums = spectrums
    @totals = totals
    @personal_counts = personal_counts
  end

  def view_template
    browse_empty @spectrums, "Spectrums"
    div(class: "grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6") do
      @spectrums.each { |spectrum| entry spectrum }
    end
  end

  private

  def entry(spectrum)
    div(class: "catalog-record") do
      div(class: "p-6") do
        h2(class: "text-xl font-bold mb-2") { link_to spectrum.name, spectrum, class: "hover:text-accent-text" }
        p(class: "text-ink-2 mb-4") { spectrum.description }
        div(class: "flex justify-between text-sm mb-4") do
          span(class: "text-red-500") { spectrum.low_label }
          whitespace
          span(class: "text-green-500") { spectrum.high_label }
        end
        div(class: "flex justify-between items-center mt-4") do
          if @personal_counts
            link_to "You have #{pluralize(@personal_counts.fetch(spectrum.id, 0), 'rating')}", spectrum, class: "text-accent-text hover:text-ink"
          end
          link_to "Total is #{pluralize(@totals.fetch(spectrum.id, 0), 'rating')}", spectrum_ratings_path(spectrum), class: "text-accent-text hover:text-ink"
        end
      end
    end
  end
end
