require "rails_helper"

RSpec.describe "Admin Figure claim review" do
  it "lets an admin publish the current revision only after adding evidence through the claim page" do
    figure = create(:figure, name: "Jordan Reyes", entity_code: "FIGURE-REYES_JORDAN")
    create(:practice, name: "Gratitude")
    create(:practice, name: "Prayer")
    sign_in create(:ace, :admin)

    visit admin_figure_claims_path
    click_link "New practice relationship"
    fill_in "Figure entity code", with: figure.entity_code
    select "Participates in", from: "Relationship"
    check "Prayer"
    check "Gratitude"
    select "Unknown", from: "State"
    click_button "Save claim"

    expect(page).to have_content("Gratitude and Prayer")
    claim = figure.figure_practice_relationships.sole
    expect(page).to have_button("Publish revision #{claim.moderation_revision}", disabled: true)
    click_link "Add attestation"
    select "Video", from: "Form"
    fill_in "Source URL", with: "https://example.com/interviews/reyes"
    fill_in "Author Figure code", with: figure.entity_code
    fill_in "Locator", with: "02:10-02:45"
    fill_in "Context", with: "Reyes describes his morning routine."
    click_button "Save attestation"

    expect(page).to have_content("02:10-02:45")
    click_button "Publish revision #{claim.reload.moderation_revision}"
    expect(page).to have_content("Decision recorded.")
    expect(claim.reload).to be_published
  end
end
