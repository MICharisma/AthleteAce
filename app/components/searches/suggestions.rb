class Searches::Suggestions < ApplicationComponent
  include Phlex::Rails::Helpers::TurboFrameTag

  def initialize(search = nil)
    @search = search
  end

  def view_template
    turbo_frame_tag "shell-search-results", target: "_top", class: "search-results", role: "listbox",
      aria: { label: "Search results" }, data: {
        search_target: "results", query: @search&.query,
        action: "turbo:before-frame-render->search#suggestions turbo:fetch-request-error->search#failed turbo:frame-missing->search#failed"
      } do
      render Searches::Results.new(@search) if @search
    end
  end
end
