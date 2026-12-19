# frozen_string_literal: true

class Payments::Breakdown < ApplicationComponent
  def initialize(classes = "shout-out-bid-totals")
    @classes = classes
  end

  def view_template
    dl(class: @classes) { yield self }
  end

  def line(label, value = nil, **attributes)
    div do
      dt { label }
      dd(**attributes) { block_given? ? yield : value }
    end
  end
end
