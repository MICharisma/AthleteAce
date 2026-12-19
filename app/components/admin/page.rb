# frozen_string_literal: true

class Admin::Page < ApplicationComponent
  def view_template
    div(class: "moderation-page people-page") { yield }
  end

  def heading(title, eyebrow: "Admin", &)
    render PageHeading.new(title, eyebrow: eyebrow), &
  end
end
