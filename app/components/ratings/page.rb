# frozen_string_literal: true

class Ratings::Page < ApplicationComponent
  register_output_helper :browse_header

  def initialize(narrow: false)
    @narrow = narrow
  end

  def view_template
    div(class: @narrow ? "mx-auto md:w-2/3 w-full" : "w-full") { yield }
  end

  def notice(text)
    p(class: "py-2 px-3 bg-green-50 mb-5 text-green-500 font-medium rounded-md inline-block", id: "notice") { text } if text.present?
  end

  def panel
    div(class: "bg-surface rounded-card overflow-hidden mb-6") do
      div(class: "p-6") { yield }
    end
  end

  def history(ratings)
    if ratings.any?
      render Ratings::History.new(ratings)
    else
      div(class: "bg-surface rounded-card  p-6 text-center") do
        p(class: "text-ink-3 mb-4") { "You haven't rated any players or teams yet." }
        p do
          plain "Browse "
          link_to "players", players_path, class: "text-accent-text hover:underline"
          plain " or "
          link_to "teams", teams_path, class: "text-accent-text hover:underline"
          plain " to start rating them."
        end
      end
    end
  end
end
