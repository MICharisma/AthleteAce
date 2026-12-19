class Searches::Form < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith
  register_value_helper :shell_search_placeholder
  register_value_helper :current_side

  def initialize(query: nil, live: false)
    @query = query
    @live = live
  end

  def view_template
    controls = { search_target: "form", action: "submit->search#submit" } if @live
    form_with url: search_path, method: :get, class: "search-form", data: controls do |form|
      form.hidden_field :side, value: current_side
      @live ? combobox(form) : search_field(form)
    end
  end

  private

  def combobox(form)
    form.label :q, shell_search_placeholder, for: "shell-search-query", class: "sr-only"
    form.search_field :q, id: "shell-search-query", placeholder: shell_search_placeholder, autocomplete: "off",
      maxlength: ShellSearch::MAX_LENGTH, role: "combobox", aria: { controls: "shell-search-results", autocomplete: "list", expanded: true },
      data: { search_target: "input", action: "input->search#search keydown->search#navigate" }
  end

  def search_field(form)
    form.label :q, shell_search_placeholder
    form.search_field :q, value: @query, required: true, maxlength: ShellSearch::MAX_LENGTH
    form.submit "Search", class: "tool-button"
  end
end
