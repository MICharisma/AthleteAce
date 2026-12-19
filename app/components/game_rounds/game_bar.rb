# frozen_string_literal: true

class GameRounds::GameBar < ApplicationComponent
  def initialize(title, scope)
    @title = title
    @scope = scope
  end

  def view_template
    header(class: "round-game-bar") do
      div do
        p(class: "eyebrow") { @title }
        p(class: "round-scope-summary") { @scope }
      end
      div(class: "round-game-progress") { yield }
    end
  end
end
