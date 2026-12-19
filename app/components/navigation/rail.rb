class Navigation::Rail < ApplicationComponent
  register_value_helper :shell_tabs
  register_value_helper :active_shell_tab
  register_value_helper :shell_pending_count
  register_value_helper :shell_streak
  register_output_helper :tier_lists_builder_tray

  def initialize(label, side:, ace:)
    @label = label
    @side = side
    @ace = ace
  end

  def view_template
    aside(class: "side-rail") do
      heading
      render SideNavigation.new(label: @label, tabs: shell_tabs, active: active_shell_tab,
        pending: @side == "mod" ? shell_pending_count : 0)
      play_actions if @side == "play" && @ace
      p(class: "shell-reading-note") { t("shell.reading") } if @side == "feed" && !@ace
      tier_lists_builder_tray
    end
  end

  private

  def heading
    div(class: "rail-heading") do
      span { @label }
      button(type: "button", class: "rail-toggle", title: t("shell.compact"),
        aria: { label: t("shell.compact"), pressed: "false", controls: "side-navigation" },
        data: { action: "rail#toggle", rail_target: "toggle" }) do
        render NitroKit::Icon.new(:panel_left_close)
      end
    end
  end

  def play_actions
    div(class: "shell-play-actions") do
      button_to play_quick_path, class: "shell-quick-round", title: t("shell.quick_round"), aria: { label: t("shell.quick_round") } do
        icon "bolt", size: 20
        span { t("shell.quick_round") }
      end
      span(class: "shell-streak") { t("shell.streak", count: shell_streak) }
    end
  end
end
