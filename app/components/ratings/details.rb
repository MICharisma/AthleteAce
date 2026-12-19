# frozen_string_literal: true

class Ratings::Details < Ratings::Page
  register_value_helper :current_ace

  def initialize(rating)
    super narrow: true
    @rating = rating
  end

  def target
    section_text("Target") { render Ratings::Target.new(@rating.rated) }
  end

  def spectrum
    section_text("Spectrum", description: @rating.spectrum.description.to_s) do
      link_to @rating.spectrum.name, spectrum_path(@rating.spectrum), class: "text-accent-text hover:underline"
    end
  end

  def score
    div(class: "mb-4") do
      h2(class: "text-xl font-semibold mb-2") { "Your Rating" }
      render Ratings::Meter.new(@rating, large: true) do
        span(class: "text-red-500") { "#{@rating.spectrum.low_label} (#{Rating::SCALE.minimum})" }
        span(class: "font-bold") { @rating.value }
        whitespace
        span(class: "text-green-500") { "#{@rating.spectrum.high_label} (#{Rating::SCALE.maximum})" }
      end
    end
  end

  def notes
    note = @rating.notes_for(current_ace)
    section_text("Notes") { note } if note.present?
  end

  def rating_date
    section_text("Rating Date") { @rating.created_at.strftime("%B %d, %Y at %I:%M %p") }
  end

  def actions
    div(class: "flex space-x-2 mt-6") do
      link_to "Edit", edit_rating_path(@rating), class: "rounded-md px-3.5 py-2.5 bg-accent text-on-accent hover:opacity-90 inline-block font-medium"
      button_to "Delete", @rating, method: :delete, class: "rounded-md px-3.5 py-2.5 bg-red-600 hover:bg-red-500 text-white inline-block font-medium", data: { turbo_confirm: "Are you sure?" }
      link_to "Back to Ratings", ratings_path, class: "rounded-md px-3.5 py-2.5 bg-surface-2 hover:bg-line inline-block font-medium"
    end
  end

  private

  def section_text(label, description: nil)
    div(class: "mb-4") do
      h2(class: "text-xl font-semibold mb-2") { label }
      p(class: "text-ink-2") { yield }
      p(class: "text-ink-3 text-sm mt-1") { description } if description
    end
  end
end
