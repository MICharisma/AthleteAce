# frozen_string_literal: true

module BillingConfig
  module_function

  def legal_entity_name
    ENV.fetch("BILLING_LEGAL_ENTITY_NAME", "MICharisma Inc.")
  end

  def business_address
    ENV.fetch("BILLING_BUSINESS_ADDRESS", "Address pending legal configuration")
  end

  def billing_email
    ENV.fetch("BILLING_CONTACT_EMAIL", ENV.fetch("MAIL_FROM_EMAIL", "accounts@mail.athleteace.win"))
  end

  def tax_statement
    ENV.fetch("BILLING_TAX_STATEMENT", "No sales tax or VAT collected on USD credit purchases.")
  end

  def terms_version
    ENV.fetch("BILLING_TERMS_VERSION", "2026-12-06")
  end

  def receipt_prefix
    ENV.fetch("BILLING_RECEIPT_PREFIX", "AA")
  end
end
