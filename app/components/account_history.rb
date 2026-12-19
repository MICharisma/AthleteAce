# frozen_string_literal: true

class AccountHistory < ApplicationComponent
  def initialize(entries, empty: nil, pagy: nil)
    @entries = entries
    @empty = empty
    @pagy = pagy
  end

  def view_template
    p { @empty } if @empty && @entries.empty?
    ul(class: "wallet-history") do
      @entries.each { |entry| li { yield entry } }
    end
    pagination @pagy if @pagy
  end
end
