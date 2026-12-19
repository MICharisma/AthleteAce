output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, t("public_pages.faq.title")
  content_for :description, t("public_pages.faq.description")
  html.div(class: "ace-public-page") do
    html.h1(class: "page-title") { t("public_pages.faq.heading") }
    html.div(class: "play-panel") do
      t("public_pages.faq.questions").each_value do |item|
        html.section do
          html.h2 { item.fetch(:question) }
          html.p { item.fetch(:answer) }
        end
      end
      html.div(class: "ace-public-links") do
        concat link_to t("public_pages.home.preview"), play_preview_path, class: "tool-button"
        concat link_to t("public_pages.home.browse"), browse_path, class: "tool-link"
      end
    end
    html.footer(class: "ace-public-links") do
      concat link_to t("public_pages.home.brand"), root_path, class: "tool-link"
      concat link_to t("public_pages.contact.link"), contact_path, class: "tool-link"
    end
  end
end
