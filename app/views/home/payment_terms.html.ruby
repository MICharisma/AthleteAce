output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Payment, credit & refund terms"
  content_for :description, "How AthleteAce credit, bids, and returns work."
  html.div(class: "ace-public-page") do
    html.header(class: "play-panel") do
      html.h1(class: "page-title") { "Payment, credit & refund terms" }
      html.p { "Version #{BillingConfig.terms_version}. These terms explain how AthleteAce credit and shout-out bids work, in US dollars." }
    end
    html.section(class: "play-panel", aria: { labelledby: "terms-credit-heading" }) do
      html.h2(id: "terms-credit-heading") { "Buying credit" }
      html.p { "Credit purchases and bids are in USD. Stripe charges your card at least $0.50 and at most $999,999.99 per purchase. A credit bid can be as small as $0.01." }
      html.p { "Every $1.00 you pay becomes $1.00 of wallet credit. AthleteAce absorbs card processing fees, so they never reduce your balance." }
      html.p { "Credit is denominated in USD, cannot be withdrawn, and cannot be transferred to another account. Once your card is charged we do not automatically refund it to the card; the amount stays in your credit wallet to spend on shout-outs and boosts." }
    end
    html.section(class: "play-panel", aria: { labelledby: "terms-bids-heading" }) do
      html.h2(id: "terms-bids-heading") { "Bids, review, and returns" }
      html.p { "Your bid is reserved while your shout-out is under review. If review approves it, the bid is spent and the post goes live." }
      html.p { "If your shout-out is declined in review, or removed or hidden afterward, 100% of the bid is returned to your AthleteAce credit wallet. Boosts on a removed post are returned the same way." }
    end
    html.section(class: "play-panel", aria: { labelledby: "terms-placement-heading" }) do
      html.h2(id: "terms-placement-heading") { "Placement and timing" }
      html.p { "Higher bids improve the weighted probability that a shout-out appears higher on the Feed. Placement is never guaranteed, and review has no fixed turnaround time." }
    end
    html.section(class: "play-panel", aria: { labelledby: "terms-billing-heading" }) do
      html.h2(id: "terms-billing-heading") { "Billing details" }
      html.dl do
        html.div do
          html.dt { "Seller" }
          html.dd { BillingConfig.legal_entity_name }
        end
        html.div do
          html.dt { "Business address" }
          html.dd { BillingConfig.business_address }
        end
        html.div do
          html.dt { "Billing contact" }
          html.dd { mail_to(BillingConfig.billing_email, class: "tool-link") }
        end
        html.div do
          html.dt { "Tax" }
          html.dd { BillingConfig.tax_statement }
        end
      end
    end
    html.footer(class: "ace-public-links") do
      concat link_to "Credit wallet", wallet_path, class: "tool-button"
      concat link_to t("public_pages.contact.link"), contact_path, class: "tool-link"
      concat link_to t("public_pages.faq.heading"), faq_path, class: "tool-link"
    end
  end
end
