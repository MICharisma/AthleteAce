require "rails_helper"

RSpec.describe "Moderation queue bulk selection and edit-and-approve", type: :interaction do
  let(:author) { create(:ace) }
  let(:reviewer) { create(:ace, role: "moderator") }

  before { sign_in reviewer }

  it "bulk approves selected submissions via the selection bar and keyboard shortcut X" do
    first = create(:quest, created_by: author, name: "First bulk quest")
    second = create(:quest, created_by: author, name: "Second bulk quest")

    visit moderation_path

    expect(page).to have_button("Approve selected", disabled: true)
    expect(page).to have_button("Reject selected", disabled: true)
    expect(page).to have_content("0 selected")

    send_keys("j", "x")
    expect(page).to have_content("1 selected")
    expect(page).to have_button("Approve selected", disabled: false)

    send_keys("j", "x")
    expect(page).to have_content("2 selected")
    expect(evaluate_script('document.querySelector("[data-mixing-board-bulk-selection-target=toggleAll]").checked')).to be(true)

    click_button "Approve selected"

    expect(page).to have_content("2 submissions approved.")
    expect(page).to have_content("Nothing waiting here.")
    expect([ first.reload, second.reload ].map(&:moderation_status)).to eq(%w[approved approved])
  end

  it "supports Select page bulk rejection with a required reason" do
    quest = create(:quest, created_by: author, name: "Bulk reject quest")
    spectrum = create(:spectrum, created_by: author, name: "Bulk reject spectrum")

    visit moderation_path
    check "Select page"
    expect(page).to have_content("2 selected")

    fill_in "Bulk decision reason", with: "Needs clearer wording"
    click_button "Reject selected"

    expect(page).to have_content("2 submissions rejected.")
    expect(quest.reload.moderation_status).to eq("rejected")
    expect(spectrum.reload.moderation_status).to eq("rejected")
  end

  it "edits and approves a pending quest inline while leaving shout-outs immutable" do
    quest = create(:quest, created_by: author, name: "Nothern backcourt", description: "Draft details")
    team = create(:team)
    buy_credit(author, amount: 500)
    shout_out = submit_credit(ace: author, target: team, message: "Fixed funded copy", bid: 125)

    visit moderation_item_path(type: "Quest", id: quest.id)

    find("details.mb-inline-edit summary").click
    fill_in "Name", with: "Northern backcourt"
    fill_in "Description", with: "Verified roster details"
    fill_in "Edit note (optional)", with: "Fixed typo before approving"
    click_button "Save edits and approve"

    expect(page).to have_content("Edits saved and submission approved.")
    expect(page).to have_css("h1", text: /Northern backcourt/i)
    expect(page).to have_content("Fixed typo before approving")
    expect(page).to have_content("Content changed")
    expect(quest.reload).to have_attributes(name: "Northern backcourt", moderation_status: "approved", moderation_revision: 2)

    visit moderation_item_path(type: "ShoutOut", id: shout_out.id)
    expect(page).to have_content("Paid shout-out content is immutable during review.")
    expect(page).to have_no_css("details.mb-inline-edit")
  end
end
