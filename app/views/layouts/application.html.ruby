output_buffer << Phlex::HTML.render_in(self) do |html|
  html.doctype
  html.html(lang: "en", "data-theme": current_theme.to_s) do
    html.head do
      html.title { content_for(:title) || "Athlete Ace" }
      html.meta(name: "description", content: content_for(:description)) if content_for?(:description)
      html.meta(name: "robots", content: "noindex") if Rails.env.development? || Rails.env.staging? || ENV["RAILWAY_ENVIRONMENT_NAME"] == "staging"
      html.meta(name: "viewport", content: "width=device-width,initial-scale=1")
      html.meta(name: "apple-mobile-web-app-capable", content: "yes")
      html.meta(name: "mobile-web-app-capable", content: "yes")
      concat csrf_meta_tags
      concat csp_meta_tag
      html.meta(name: "app-analytics", content: analytics_context.to_json)
      concat yield :head
      html.link(rel: "icon", href: "/icon.png", type: "image/png")
      html.link(rel: "icon", href: "/icon.svg", type: "image/svg+xml")
      html.link(rel: "apple-touch-icon", href: "/icon.png")
      html.link(rel: "preconnect", href: "https://fonts.googleapis.com")
      html.link(rel: "preconnect", href: "https://fonts.gstatic.com", crossorigin: true)
      html.link(href: "https://fonts.googleapis.com/css2?family=Big+Shoulders:opsz,wght@10..72,500..900&family=Instrument+Sans:wdth,wght@75..100,400..700&family=JetBrains+Mono:wght@400;500;600&display=swap", rel: "stylesheet")
      concat stylesheet_link_tag "nitro_kit", "engagements", "data-turbo-track": "reload"
      concat stylesheet_link_tag "attempts", "division_guessing_games", "filtered_show", "strength_training", "tailwind", "data-turbo-track": "reload"
      concat javascript_importmap_tags
      if ENV["UMAMI_SCRIPT_URL"].present? && ENV["UMAMI_WEBSITE_ID"].present?
        html.script(defer: true, src: ENV["UMAMI_SCRIPT_URL"], data: {
            website_id: ENV["UMAMI_WEBSITE_ID"], domains: ENV["UMAMI_DOMAINS"], exclude_search: "true", exclude_hash: "true"
          })
      end
    end
    html.body("data-side": current_side.to_s, "data-controller": "theme", "data-theme-preference-value": current_theme.to_s) do
      if (lab_ctx = lab_database_context)
        html.div(role: "status", class: "bg-amber-950/90 text-amber-100 border-b border-amber-500/40 px-4 py-1.5 text-xs font-mono flex flex-wrap items-center justify-between gap-2") do
          html.span do
            html.strong { "LAB DB:" }
            html.whitespace
            concat lab_ctx[:profile]
            if lab_ctx[:seed].present?
              html.plain " · seed "
              concat lab_ctx[:seed]
            end
            html.plain " ("
            concat lab_ctx[:database]
            html.plain ")"
          end
          html.span(class: "opacity-80") do
            html.plain "Switch back: "
            html.code { "bin/lab use default" }
          end
        end
      end
      concat link_to "Skip to content", "#main-content", class: "shell-skip-link"
      concat render "layouts/navigation"
      html.div(class: "shell-layout", "data-controller": "rail") do
        concat render "layouts/side_links"
        html.main(id: "main-content", tabindex: "-1", class: "app-main min-w-0 px-4") do
          concat render_floating_spectrum_picker if content_for?(:rating_sliders)
          if notice
            html.div(class: "flash-notice", role: "alert") do
              html.span(class: "block sm:inline") { notice }
            end
          end
          if alert
            html.div(class: "flash-alert", role: "alert") do
              html.span(class: "block sm:inline") { alert }
            end
          end
          concat render "posting_statuses/banner" if current_ace && !content_for?(:posting_status)
          concat yield
        end
      end
    end
  end
end
