# frozen_string_literal: true

class Moderation::Reports < ApplicationComponent
  include Phlex::Rails::Helpers::TimeAgoInWords

  register_output_helper :browse_header

  def heading(title, back, path)
    view_context.content_for :title, title
    browse_header title, eyebrow: "Moderate" do
      link_to back, path, class: "tool-button"
    end
  end
end
