output_buffer << Phlex::HTML.render_in(self) do |html|
  html.header(class: "navigation-container", "data-controller": "shell search", "data-search-context-value": "#{current_ace ? "ace-#{current_ace.id}" : 'visitor'}:#{current_side}", "data-action": "turbo:before-cache@document->shell#close turbo:before-render@document->shell#close turbo:before-cache@document->search#close turbo:before-render@document->search#close keydown@window->search#shortcut") do
    html.div(class: "navigation-inner") do
      concat(link_to root_path, class: "ace-brand", aria: { label: "Athlete Ace home" } do
        html.span(class: "ace-brand-mark") { icon "bolt", size: 24 }
        html.whitespace
        html.span { "Athlete Ace" }
      end)
      html.nav(class: "shell-sides", "aria-label": "Switch sides") do
        shell_sides.each do |side, label, glyph, path|
          concat(link_to path, class: "shell-side #{'active' if current_side == side}", data: { side: side }, aria: { current: current_side == side ? "page" : nil, label: label } do
            concat icon glyph, size: 20
            html.span(class: "shell-side-label") { label }
            if side == "play" && !ace_signed_in?
              html.span(class: "shell-preview") { "Preview" }
            end
            if side == "mod" && shell_pending_count.positive?
              html.span(class: "shell-badge", "aria-label": "#{pluralize(shell_pending_count, 'submission')} waiting") { shell_pending_count }
            end
          end)
        end
      end
      html.div(class: "nav-account") do
        concat(link_to search_path(side: current_side), class: "shell-search-toggle", aria: { label: shell_search_placeholder, expanded: false, haspopup: "dialog", controls: "shell-search" }, data: { search_target: "toggle", action: "search#open" } do
          concat icon "search", size: 20
          html.span(class: "shell-search-label") { shell_search_placeholder }
          html.whitespace
          html.kbd { "⌘K" }
        end)
        unless ace_signed_in?
          concat google_sign_in_button || link_to("Sign In", new_ace_session_path, class: "auth-link")
        end
        html.button(type: "button", class: "shell-account-toggle", "aria-label": (ace_signed_in? ? 'Account menu' : 'Appearance').to_s, "aria-expanded": "false", "aria-controls": "shell-account", "data-shell-target": "toggle", "data-action": "shell#open") { ace_signed_in? ? ace_avatar(current_ace) : icon("sun", size: 22) }
      end
    end
    concat render "layouts/account_menu"
    concat render "searches/palette"
  end
end
