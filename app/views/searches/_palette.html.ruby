output_buffer << Phlex::HTML.render_in(self) do |html|
  html.dialog(id: "shell-search", class: "shell-search-dialog", "data-search-target": "dialog", "data-action": "close->search#closed click->search#backdrop", "aria-labelledby": "shell-search-title") do
    html.div(class: "search-heading") do
      html.h2(id: "shell-search-title") { "Search" }
      html.button(type: "button", class: "tool-button", "aria-label": "Close search", "data-action": "search#close") { icon "x", size: 18 }
    end
    concat(form_with url: search_path, method: :get, class: "search-form", data: { search_target: "form", action: "submit->search#submit" } do |form|
      concat form.hidden_field :side, value: current_side
      concat form.label :q, shell_search_placeholder, for: "shell-search-query", class: "sr-only"
      concat form.search_field :q, id: "shell-search-query", placeholder: shell_search_placeholder, autocomplete: "off", maxlength: 80,
        role: "combobox", aria: { controls: "shell-search-results", autocomplete: "list", expanded: true },
        data: { search_target: "input", action: "input->search#search keydown->search#navigate" }
    end)
    html.p(class: "search-status", role: "status", "data-search-target": "status") { "Enter at least 2 characters." }
    html.section(class: "search-recents", "data-search-target": "recents", hidden: true) do
      html.h3 { "Recent searches" }
      html.div("data-search-target": "recentList")
      html.button(type: "button", class: "tool-link", "data-action": "search#clearRecents") { "Clear recent searches" }
    end
    html.div(id: "shell-search-results", class: "search-results", role: "listbox", "aria-label": "Search results", "data-search-target": "results")
    html.p(class: "search-keyboard-hint") do
      html.kbd { "↑" }
      html.whitespace
      html.kbd { "↓" }
      html.plain " to choose · "
      html.kbd { "Enter" }
      html.plain " to open · "
      html.kbd { "Esc" }
      html.plain " to close"
    end
  end
end
