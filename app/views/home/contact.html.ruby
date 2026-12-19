output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, t("public_pages.contact.title")
  content_for :description, t("public_pages.contact.description")
  html.div(class: "ace-public-page") do
    html.header(class: "play-panel") do
      html.h1(class: "page-title") { t("public_pages.contact.heading") }
      html.p { t("public_pages.contact.description") }
      html.p { mail_to("mike@micharisma.com", subject: "Athlete Ace", class: "tool-link") }
    end
    html.section(id: "content-requests", class: "play-panel", aria: { labelledby: "content-requests-heading" }) do
      html.h2(id: "content-requests-heading") { t("public_pages.contact.requests.heading") }
      html.p { t("public_pages.contact.requests.removal") }
      html.p { t("public_pages.contact.requests.opt_out") }
      html.p { t("public_pages.contact.requests.details") }
      html.p { mail_to("mike@micharisma.com", t("public_pages.contact.requests.email"),
        subject: t("public_pages.contact.requests.subject"), class: "tool-link") }
    end
    html.section(class: "play-panel", aria: { labelledby: "independence-heading" }) do
      html.h2(id: "independence-heading") { t("public_pages.contact.independence_heading") }
      html.p { t("public_pages.independence") }
      html.p { t("public_pages.fan_credit") }
    end
    html.footer(class: "ace-public-links") do
      concat link_to t("public_pages.faq.heading"), faq_path, class: "tool-link"
      concat link_to "Payment & refund terms", payment_terms_path, class: "tool-link"
    end
  end
end
