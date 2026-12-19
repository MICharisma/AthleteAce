# frozen_string_literal: true

class Ratings::Editor < ApplicationComponent
  register_value_helper :new_polymorphic_path

  def initialize(title)
    @title = title
  end

  def view_template
    div(class: "mx-auto md:w-2/3 w-full") do
      h1(class: "font-bold text-3xl mb-6") { @title }
      div(class: "bg-white rounded-lg shadow-md overflow-hidden p-6 mb-6") { yield }
    end
  end

  def about(record)
    div(class: "mb-6") do
      h2(class: "font-semibold text-xl mb-2") { "About #{record.name}" }
      case record
      when Player
        related "Team", record.team
        if (position = record.primary_position)
          p(class: "text-gray-600") { "Position: #{position.name}" }
        end
      when Team
        related "League", record.league
        related "Stadium", record.stadium if record.stadium
      end
    end
  end

  def target(record)
    div(class: "mb-6") do
      h2(class: "font-semibold text-xl mb-2") { render Ratings::Target.new(record, editing: true) }
    end
  end

  def choose_spectrum(record, spectrums)
    h2(class: "font-semibold text-xl mb-4") { "Select a Spectrum to Rate On" }
    div(class: "grid grid-cols-1 md:grid-cols-2 gap-4 mb-6") do
      spectrums.each { |spectrum| option_for record, spectrum }
    end
    div(class: "mt-4") { link_to "Back", record, class: "rounded-md px-3.5 py-2.5 bg-gray-100 hover:bg-gray-200 inline-block font-medium" }
  end

  def rating_form(rating, spectrum, heading:, cancel:)
    h2(class: "font-semibold text-xl mb-4") { heading }
    render Ratings::ScoreForm.new(rating, spectrum, cancel: cancel)
  end

  private

  def related(description, record)
    p(class: "text-gray-600") do
      plain "#{description}: "
      link_to record.name, record, class: "text-blue-600 hover:underline"
    end
  end

  def option_for(record, spectrum)
    path = new_polymorphic_path([ record, :rating ], spectrum_id: spectrum.id)
    link_to path, class: "block p-4 border rounded-lg hover:bg-blue-50 hover:border-blue-300 transition-colors" do
      h3(class: "font-medium text-lg mb-1") { spectrum.name }
      p(class: "text-gray-600 text-sm mb-2") { spectrum.description }
      div(class: "flex justify-between text-xs") do
        span(class: "text-red-500") { spectrum.low_label }
        whitespace
        span(class: "text-green-500") { spectrum.high_label }
      end
    end
  end
end
