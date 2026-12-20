require "rails_helper"

RSpec.describe "My ratings" do
  let(:ace) { create :ace }
  let(:spectrum) { create :familiarity }
  let!(:rating) { create :rating, ace: ace, rated: create(:team), spectrum: spectrum, value: 80 }

  before { sign_in ace }

  def entry(record)
    find "#rating_#{record.id}"
  end

  it "changes appearance from the account menu without losing a note in progress" do
    visit ratings_path
    within entry(rating) do
      click_link "Edit"
      fill_in "Notes (Optional)", with: "Still drafting"
    end
    find('[aria-label="Account menu"]').click
    within("dialog[open]") { click_button "Dark" }
    expect(page).to have_css('html[data-theme="dark"]')
    expect(page).to have_no_css("dialog[open]")
    expect(entry(rating)).to have_field("Notes (Optional)", with: "Still drafting")
    find('[aria-label="Account menu"]').click
    expect(page).to have_css('.shell-theme-choice[aria-pressed="true"]', text: "Dark", count: 1)
  end

  it "edits one entry without discarding another draft, including when the score gets a new id" do
    other = create :rating, ace: ace, rated: create(:player), spectrum: spectrum, value: 110
    visit ratings_path
    within entry(other) do
      click_link "Edit"
      fill_in "Notes (Optional)", with: "Still drafting"
    end
    within entry(rating) do
      click_link "Edit"
      fill_in "Notes (Optional)", with: "Great late run"
      click_button "Save Rating"
    end

    expect(page).to have_current_path(ratings_path)
    expect(rating.reload).to be_archived
    updated = ace.ratings.active.find_by!(rated: rating.rated)
    expect(updated.moderation_status).to eq("pending")
    expect(entry(updated)).to have_content("Great late run")
    within entry(other) do
      expect(page).to have_field("Notes (Optional)", with: "Still drafting")
      click_link "Cancel"
      expect(page).to have_no_field("Notes (Optional)")
    end
    expect(other.reload.notes).not_to eq("Still drafting")
    within(entry(updated)) { click_link "Edit" }
    expect(entry(updated)).to have_field("Notes (Optional)", with: "Great late run")
  end

  it "shows validation errors in the editor and keeps the original rating" do
    visit ratings_path
    within entry(rating) do
      click_link "Edit"
      fill_in "Notes (Optional)", with: "x" * 2001
      click_button "Save Rating"
    end
    expect(entry(rating)).to have_content("is too long")
    expect(entry(rating)).to have_css('[role="alert"][autofocus]')
    expect(entry(rating)).to have_field("Notes (Optional)", with: "x" * 2001)
    expect(ace.ratings.active.sole).to eq(rating)
  end

  it "offers inline controls only for the viewer's own entries in a shared spectrum list" do
    other = create :rating, rated: create(:player), spectrum: spectrum, notes: "Waiting for review"
    visit spectrum_ratings_path(spectrum)
    expect(entry(other)).to have_no_link("Edit")
    expect(entry(other)).to have_no_button("Delete")
    expect(entry(other)).to have_no_content("Waiting for review")
    within(entry(rating)) { click_link "Edit" }
    expect(entry(rating)).to have_field("Notes (Optional)")
  end

  it "shows the empty state when the last rating is removed" do
    visit ratings_path
    evaluate_script "document.querySelector('main').dataset.mounted = 'yes'"
    dismiss_confirm("Are you sure?") { within(entry(rating)) { click_button "Delete" } }
    expect(page).to have_css(".rating-history-entry")
    accept_confirm("Are you sure?") { within(entry(rating)) { click_button "Delete" } }
    expect(page).to have_content("Rating was successfully removed.")
    expect(page).to have_content("You haven't rated any players or teams yet.")
    expect(page).to have_css('main[data-mounted="yes"]')
    expect(page).to have_no_css(".rating-history-entry")
    expect(ace.ratings).to be_empty
  end

  it "shows the new and archived scores on the spectrum as on a direct visit" do
    visit spectrum_path(spectrum)
    within entry(rating) do
      click_link "Edit"
      fill_in "Notes (Optional)", with: "Strong finish"
      click_button "Save Rating"
    end
    expect(page).to have_current_path(spectrum_path(spectrum))
    expect(page).to have_css(".rating-history-entry", count: 2)
    expect(page).to have_content("Strong finish")
    expect(entry(rating)).to have_no_field("Notes (Optional)")
    refresh
    expect(page).to have_css(".rating-history-entry", count: 2)
  end
end
