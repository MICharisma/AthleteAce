output_buffer << Phlex::HTML.render_in(self) do |html|
  label = shell_sides.assoc(current_side).second
  html.aside(class: "side-rail") do
    html.div(class: "rail-heading") do
      html.span { label }
      html.button(type: "button", class: "rail-toggle", aria: { label: t("shell.compact"), pressed: "false", controls: "side-navigation" },
        data: { action: "rail#toggle", rail_target: "toggle" }, title: t("shell.compact")) { render NitroKit::Icon.new(:panel_left_close) }
    end
    concat render SideNavigation.new(label: label, tabs: shell_tabs, active: active_shell_tab,
      pending: current_side == "mod" ? shell_pending_count : 0)
    if current_side == "play" && current_ace
      html.div(class: "shell-play-actions") do
        concat(button_to play_quick_path, class: "shell-quick-round", title: t("shell.quick_round"), aria: { label: t("shell.quick_round") } do
          concat icon "bolt", size: 20
          html.span { t("shell.quick_round") }
        end)
        html.span(class: "shell-streak") { t("shell.streak", count: shell_streak) }
      end
    elsif current_side == "feed" && !current_ace
      html.p(class: "shell-reading-note") { t("shell.reading") }
    end
    concat tier_lists_builder_tray
  end
end
