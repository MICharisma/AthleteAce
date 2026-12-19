# frozen_string_literal: true

class Ratings::Meter < ApplicationComponent
  def initialize(rating, large: false)
    @rating = rating
    @large = large
  end

  def view_template
    background = @large ? "w-full bg-line rounded-full h-4 mb-2" : "w-full bg-line rounded-full h-2.5"
    height = @large ? "h-4" : "h-2.5"
    color = @rating.negative? ? "bg-red-600" : "bg-green-600"
    div(class: background) do
      div(class: "#{color} #{height} rounded-full", style: "width: #{@rating.percentage_value}%")
    end
    div(class: @large ? "flex justify-between text-sm" : "flex justify-between text-xs mt-1") { yield }
  end
end
