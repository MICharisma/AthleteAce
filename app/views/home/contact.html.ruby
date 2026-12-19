output_buffer << PublicPage.new(:contact).render_in(self) do |page|
  page.contact_information
  page.content_requests
  page.affiliations

  page.footer_links do
    page.faq_link
    page.link_to t("public_pages.payment_terms.link"), payment_terms_path, class: "tool-link"
  end
end
