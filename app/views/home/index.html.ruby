output_buffer << PublicPage.new(:home).render_in(self) do |page|
  page.welcome { page.preview_and_browse }
  page.practice
  page.fan_feed

  page.footer_links do
    page.faq_link
    page.contact_link
  end
end
