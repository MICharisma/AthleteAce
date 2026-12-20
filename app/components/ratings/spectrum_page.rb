# frozen_string_literal: true

class Ratings::SpectrumPage < Ratings::Page
  register_value_helper :admin_signed_in?

  def initialize(spectrum)
    super()
    @spectrum = spectrum
  end

  def heading
    browse_header @spectrum.name do
      if admin_signed_in?
        link_to "Edit", edit_spectrum_path(@spectrum), class: "tool-button"
        button_to "Delete", @spectrum, method: :delete, class: "tool-button", data: { turbo_confirm: "Are you sure? This will delete all ratings on this spectrum." }
      end
    end
  end

  def description
    div(class: "mb-6") do
      h2(class: "text-lg font-semibold mb-2") { "Description" }
      p(class: "text-ink-2") { @spectrum.description }
    end
  end

  def scale
    div(class: "mb-6") do
      h2(class: "text-lg font-semibold mb-2") { "Scale" }
      div(class: "flex items-center") do
        div(class: "w-full bg-line rounded-full h-4") do
          div(class: "flex justify-between px-2 text-xs") do
            span(class: "text-ink-2") { Rating::SCALE.minimum }
            whitespace
            span(class: "text-ink-2") { Rating::SCALE.maximum }
          end
        end
      end
      p(class: "text-ink-2 text-xs") { "Neutral: #{Rating::SCALE.neutral_value}" }
      div(class: "flex justify-between mt-1") do
        span(class: "text-red-500 font-medium") { @spectrum.low_label }
        whitespace
        span(class: "text-green-500 font-medium") { @spectrum.high_label }
      end
    end
  end

  def my_ratings(ratings)
    return if ratings.blank?

    div(class: "spectrum-ratings") do
      h2(class: "font-bold text-2xl mb-4") { "Your Ratings on this Spectrum" }
      render Ratings::History.new(ratings, on_spectrum: true)
    end
  end

  def back
    div(class: "mb-6") { link_to "Back to Spectrums", spectrums_path, class: "rounded-md px-3.5 py-2.5 bg-surface-2 hover:bg-line inline-block font-medium" }
  end
end
