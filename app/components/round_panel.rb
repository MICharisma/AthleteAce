# frozen_string_literal: true

class RoundPanel < ApplicationComponent
  def initialize(title, id: nil)
    @title = title
    @id = id
  end

  def view_template
    section(class: "round-panel", aria: { labelledby: @id }) do
      h2(id: @id, class: "profile-section-title") { @title }
      yield
    end
  end
end
