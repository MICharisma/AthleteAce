class ResultsFrame < ApplicationComponent
  include Phlex::Rails::Helpers::TurboFrameTag
  register_value_helper :results_frame_id
  register_output_helper :render_floating_spectrum_picker

  def initialize(page = nil)
    @page = page
  end

  def view_template
    turbo_frame_tag results_frame_id, target: "_top", class: "index-results", data: {
      controller: "results", turbo_action: "advance", title: view_context.content_for(:title),
      action: "click->results#route:capture submit->results#route:capture turbo:before-frame-render->results#prepare:self"
    } do
      @page ? render(@page) : yield(self)
      render_floating_spectrum_picker if view_context.content_for?(:rating_sliders)
    end
  end
end
