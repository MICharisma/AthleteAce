output_buffer << PublicPage.new(:faq).render_in(self) do |page|
  page.render SiteGuide.new
  page.footer_links do
    page.link_to t("public_pages.home.brand"), root_path, class: "tool-link"
    page.contact_link
  end
end
