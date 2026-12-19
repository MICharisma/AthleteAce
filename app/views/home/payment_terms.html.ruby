output_buffer << Payments::Terms.render_in(self) do |page|
  page.version
  page.policy :credit
  page.policy :bids
  page.policy :placement
  page.billing_details

  page.footer_links do
    page.link_to t("public_pages.payment_terms.wallet"), wallet_path, class: "tool-button"
    page.contact_link
    page.faq_link
  end
end
