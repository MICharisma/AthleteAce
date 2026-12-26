class ApplicationLayout < ApplicationComponent
  register_output_helper :csrf_meta_tags
  register_output_helper :csp_meta_tag
  register_output_helper :stylesheet_link_tag
  register_output_helper :javascript_importmap_tags
  register_value_helper :shell_sides
  register_value_helper :current_ace
  register_output_helper :page_meta_tags

  def initialize(theme, home: false, full_bleed: false)
    @theme = theme.to_s
    @home = home
    @full_bleed = full_bleed
  end

  def view_template
    doctype
    html(lang: "en", data: { theme: @theme }) { yield }
  end

  def metadata(analytics)
    page_meta_tags
    meta(name: "view-transition", content: "same-origin")
    meta(name: "viewport", content: "width=device-width,initial-scale=1")
    meta(name: "apple-mobile-web-app-capable", content: "yes")
    meta(name: "mobile-web-app-capable", content: "yes")
    csrf_meta_tags
    csp_meta_tag
    meta(name: "app-analytics", content: analytics.to_json)
  end

  def assets
    link(rel: "icon", href: "/icon.png", type: "image/png")
    link(rel: "icon", href: "/icon.svg", type: "image/svg+xml")
    link(rel: "apple-touch-icon", href: "/icon.png")
    link(rel: "preconnect", href: "https://fonts.googleapis.com")
    link(rel: "preconnect", href: "https://fonts.gstatic.com", crossorigin: true)
    link(href: "https://fonts.googleapis.com/css2?family=Big+Shoulders:opsz,wght@10..72,500..900&family=Instrument+Sans:wdth,wght@75..100,400..700&family=JetBrains+Mono:wght@400;500;600&display=swap", rel: "stylesheet")
    stylesheet_link_tag "nitro_kit", "engagements", "signal_chain_link", "data-turbo-track": "reload"
    stylesheet_link_tag "attempts", "division_guessing_games", "filtered_show", "strength_training", "tailwind", "site_guide", "data-turbo-track": "reload"
    javascript_importmap_tags
  end

  def analytics_script
    if ENV["UMAMI_SCRIPT_URL"].present? && ENV["UMAMI_WEBSITE_ID"].present?
      script(defer: true, src: ENV["UMAMI_SCRIPT_URL"], data: {
          website_id: ENV["UMAMI_WEBSITE_ID"], domains: ENV["UMAMI_DOMAINS"], exclude_search: "true", exclude_hash: "true"
        })
    end
  end

  def shell(side)
    @side = side
    @sides = shell_sides
    body(class: ("visitor-home" if @home), data: {
      side: side.to_s, controller: "theme motion", theme_preference_value: @theme,
      action: "turbo:frame-render->motion#reveal invalid->motion#point:capture turbo:click->motion#carry turbo:before-render@document->motion#receive turbo:before-stream-render@document->motion#highlight turbo:frame-missing->motion#redirect"
    }) { yield }
  end

  def lab_banner(lab)
    div(role: "status", class: "bg-amber-950/90 text-amber-100 border-b border-amber-500/40 px-4 py-1.5 text-xs font-mono flex flex-wrap items-center justify-between gap-2") do
      span do
        strong { "LAB DB:" }
        whitespace
        plain lab[:profile]
        if lab[:seed].present?
          plain " · seed "
          plain lab[:seed]
        end
        plain " ("
        plain lab[:database]
        plain ")"
      end
      span(class: "opacity-80") do
        plain "Switch back: "
        code { "bin/lab use default" }
      end
    end
  end

  def navigation
    link_to "Skip to content", "#main-content", class: "shell-skip-link"
    render Navigation::Header.new(@sides, active: (@side unless @full_bleed), ace: current_ace, theme: @theme, home: @home)
  end

  def content
    return main(id: "main-content", tabindex: "-1") { yield } if @home || @full_bleed

    div(class: "shell-layout", data: { controller: "rail" }) do
      render Navigation::Rail.new(@sides.assoc(@side).second, side: @side, ace: current_ace)
      main(id: "main-content", tabindex: "-1", class: "app-main min-w-0 px-4") { yield }
    end
  end

  def message(kind, text)
    div(class: "flash-#{kind}", role: "alert") do
      span(class: "block sm:inline") { text }
    end
  end
end
