# frozen_string_literal: true

class Payments::Terms < PublicPage
  def initialize
    super :payment_terms
  end

  def version
    introduction t("public_pages.payment_terms.title"), t("public_pages.payment_terms.intro", version: BillingConfig.terms_version)
  end

  def policy(topic)
    copy = t("public_pages.payment_terms.#{topic}")
    panel copy.fetch(:heading), *copy.fetch(:paragraphs), heading_id: "terms-#{topic}-heading"
  end

  def billing_details
    labels = t("public_pages.payment_terms.billing")
    panel labels.fetch(:heading), heading_id: "terms-billing-heading" do
      render Payments::Breakdown.new(nil) do |details|
        details.line labels.fetch(:seller), BillingConfig.legal_entity_name
        details.line labels.fetch(:address), BillingConfig.business_address
        details.line(labels.fetch(:contact)) { mail_to BillingConfig.billing_email, class: "tool-link" }
        details.line labels.fetch(:tax), BillingConfig.tax_statement
      end
    end
  end
end
