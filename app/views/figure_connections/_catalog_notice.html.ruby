output_buffer << Phlex::HTML.render_in(self) do |html|
  html.p(class: "round-caption") { t("public_pages.independence") }
  concat link_to t("public_pages.contact.requests.link"), contact_path(anchor: "content-requests"), class: "tool-link"
end
