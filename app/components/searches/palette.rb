class Searches::Palette < ApplicationComponent
  def view_template
    dialog(id: "shell-search", class: "shell-search-dialog", aria: { labelledby: "shell-search-title" },
      data: { search_target: "dialog", action: "close->search#closed click->search#backdrop" }) do
      heading
      render Searches::Form.new(live: true)
      p(class: "search-status", role: "status", data: { search_target: "status" }) { t("shell.search_prompt") }
      recent_searches
      div(id: "shell-search-results", class: "search-results", role: "listbox", aria: { label: "Search results" }, data: { search_target: "results" })
      keyboard_hint
    end
  end

  private

  def heading
    div(class: "search-heading") do
      h2(id: "shell-search-title") { "Search" }
      button(type: "button", class: "tool-button", "aria-label": "Close search", "data-action": "search#close") { icon "x", size: 18 }
    end
  end

  def recent_searches
    section(class: "search-recents", "data-search-target": "recents", hidden: true) do
      h3 { "Recent searches" }
      div("data-search-target": "recentList")
      button(type: "button", class: "tool-link", "data-action": "search#clearRecents") { "Clear recent searches" }
    end
  end

  def keyboard_hint
    p(class: "search-keyboard-hint") do
      kbd { "↑" }
      whitespace
      kbd { "↓" }
      plain " to choose · "
      kbd { "Enter" }
      plain " to open · "
      kbd { "Esc" }
      plain " to close"
    end
  end
end
