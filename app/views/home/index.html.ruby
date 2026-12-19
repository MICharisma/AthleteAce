output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, t("public_pages.home.title")
  content_for :description, t("public_pages.home.description")
  html.div(class: "ace-public-page") do
    html.header(class: "play-panel") do
      html.p(class: "eyebrow") { t("public_pages.home.brand") }
      html.h1(class: "page-title") { t("public_pages.home.heading") }
      html.p { t("public_pages.home.intro") }
      html.div(class: "ace-public-links") do
        concat link_to t("public_pages.home.preview"), play_preview_path, class: "tool-button"
        concat link_to t("public_pages.home.browse"), browse_path, class: "tool-link"
      end
    end
    html.section(class: "play-panel") do
      html.h2 { t("public_pages.home.practice_heading") }
      html.p { t("public_pages.home.practice") }
    end
    html.section(class: "play-panel") do
      html.h2 { t("public_pages.home.feed_heading") }
      html.p { t("public_pages.home.feed") }
      concat link_to t("public_pages.home.read_feed"), feed_path, class: "tool-link"
    end
    html.footer(class: "ace-public-links") do
      concat link_to t("public_pages.faq.heading"), faq_path, class: "tool-link"
      concat link_to t("public_pages.contact.link"), contact_path, class: "tool-link"
    end
  end
end
