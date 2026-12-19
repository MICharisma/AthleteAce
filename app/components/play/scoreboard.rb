# frozen_string_literal: true

class Play::Scoreboard < ApplicationComponent
  def initialize(label, classes: nil)
    @label = label
    @classes = classes
  end

  def view_template
    section(class: [ "play-scoreboard", @classes ], aria: { label: @label }) { yield }
  end

  def score(label, value, detail)
    div do
      span(class: "eyebrow") { label }
      whitespace
      strong { value }
      whitespace
      span { detail }
    end
  end
end
