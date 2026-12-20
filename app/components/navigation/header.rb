class Navigation::Header < ApplicationComponent
  register_value_helper :shell_pending_count
  register_value_helper :shell_search_placeholder
  register_value_helper :google_sign_in_button
  register_output_helper :ace_avatar

  def initialize(sides, active:, ace:, theme:, home: false)
    @sides = sides
    @active = active
    @ace = ace
    @theme = theme
    @home = home
  end

  def view_template
    header(class: "navigation-container", data: controls) do
      div(class: "navigation-inner") do
        brand
        @home ? visitor_links : side_switcher
        account_controls
      end
      render Navigation::AccountMenu.new(@ace, theme: @theme)
      render Searches::Palette.new
    end
  end

  private

  def controls
    {
      controller: "shell search",
      search_context_value: "#{@ace ? "ace-#{@ace.id}" : 'visitor'}:#{@active}",
      action: %w[
        turbo:before-cache@document->shell#close turbo:before-render@document->shell#close
        turbo:before-cache@document->search#close turbo:before-render@document->search#close
        keydown@window->search#shortcut
      ].join(" ")
    }
  end

  def brand
    link_to root_path, class: "ace-brand", aria: { label: "Athlete Ace home" } do
      img(class: "ace-brand-mark", src: "/icon.svg", alt: "", width: 40, height: 40)
      whitespace
      span { "Athlete Ace" }
    end
  end

  def visitor_links
    nav(class: "visitor-links", aria: { label: t("public_pages.home.navigation") }) do
      link_to t("public_pages.home.play_link"), strength_path
      link_to t("public_pages.home.browse_link"), browse_path
      link_to t("public_pages.home.feed_link"), feed_path
    end
  end

  def side_switcher
    nav(class: "shell-sides", aria: { label: "Switch sides" }) do
      @sides.each do |side, label, glyph, path|
        active = @active == side
        link_to path, class: "shell-side #{'active' if active}", data: { side: side }, aria: { current: active ? "page" : nil, label: label } do
          icon glyph, size: 20
          span(class: "shell-side-label") { label }
          span(class: "shell-preview") { "Preview" } if side == "play" && !@ace
          pending_badge shell_pending_count if side == "mod"
        end
      end
    end
  end

  def pending_badge(count)
    return unless count.positive?

    span(class: "shell-badge", aria: { label: "#{pluralize(count, 'submission')} waiting" }) { count }
  end

  def account_controls
    div(class: "nav-account") do
      search_button
      sign_in unless @ace
      button(type: "button", class: "shell-account-toggle", data: { shell_target: "toggle", action: "shell#open" },
        aria: { label: @ace ? "Account menu" : "Appearance", expanded: "false", controls: "shell-account" }) do
        @ace ? ace_avatar(@ace) : icon("sun", size: 22)
      end
    end
  end

  def search_button
    label = shell_search_placeholder
    link_to search_path(side: @active), class: "shell-search-toggle",
      aria: { label: label, expanded: false, haspopup: "dialog", controls: "shell-search" },
      data: { search_target: "toggle", action: "search#open" } do
      icon "search", size: 20
      span(class: "shell-search-label") { label }
      whitespace
      kbd { "⌘K" }
    end
  end

  def sign_in
    if (google = google_sign_in_button)
      raw google
    else
      link_to "Sign In", new_ace_session_path, class: "auth-link"
    end
  end
end
