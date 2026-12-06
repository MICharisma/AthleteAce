require "rails_helper"

RSpec.describe "Payment terms" do
  def expect_terms
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Payment, credit &amp; refund terms")
    expect(response.body).to include("$0.01", "$0.50", "$999,999.99")
    expect(response.body).to include("Every $1.00 you pay becomes $1.00 of wallet credit")
    expect(response.body).to include("cannot be withdrawn", "cannot be transferred")
    expect(response.body).to include("100% of the bid is returned")
    expect(response.body).to include("Placement is never guaranteed")
    expect(response.body).to include(BillingConfig.legal_entity_name, BillingConfig.business_address,
      BillingConfig.billing_email, BillingConfig.tax_statement, BillingConfig.terms_version)
  end

  it "is public" do
    get payment_terms_path
    expect_terms
  end

  it "renders for a signed-in account" do
    sign_in create(:ace)
    get payment_terms_path
    expect_terms
  end

  it "is linked from the contact page" do
    get contact_path
    expect(response.body).to include(%(href="#{payment_terms_path}"))
  end
end
