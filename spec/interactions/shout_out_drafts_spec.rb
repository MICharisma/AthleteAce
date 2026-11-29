require "rails_helper"

RSpec.describe "Writing private shout-out drafts" do
  context "for a signed-in fan" do
    let(:ace) { create(:ace) }
    let!(:player) { create(:player, first_name: "Jalen", last_name: "Brunson") }
    let(:count) { '[data-draft-composer-target="count"]' }

    before { sign_in ace }

    def edit_draft
      draft = ace.shout_out_drafts.create!(target: player, message: "What a finish!")
      visit edit_shout_out_draft_path(draft)
      draft
    end

    it "searches for a target and saves a draft with an emoji" do
      visit feed_path
      click_link "Write a shout-out"
      expect(page).to have_button("Save draft", disabled: true)
      fill_in "Search players and teams", with: "Brunson"
      find('button[aria-label="Choose Jalen Brunson"]').click
      expect(page).to have_css(".draft-selected", text: player.name)
      fill_in "Your message", with: "What a finish! "
      find('button[aria-label="Add applause emoji"]').click
      expect(page).to have_css('[data-draft-composer-target="preview"]', text: "What a finish! 👏")
      expect(page).to have_css(count, text: "16 characters")
      click_button "Save draft"
      expect(page).to have_content("Draft saved. Only you can see it.")
      expect(page).to have_field("Your message", with: "What a finish! 👏")
      expect(ace.shout_out_drafts.sole.target).to eq(player)
    end

    it "selects a visibly engaged player from the quick picks" do
      hidden = create(:player, first_name: "Hidden", last_name: "Player")
      unengaged = create(:player, first_name: "Unengaged", last_name: "Player")
      ace.engagements.bookmark.create!(engageable: player)
      ace.engagements.favorite.create!(engageable: player)
      ace.engagements.favorite.create!(engageable: hidden)
      ace.engagements.hide.create!(engageable: hidden)

      visit new_shout_out_draft_path
      within(".draft-engaged-players") do
        expect(page).to have_button("Choose #{player.name}", count: 1)
        expect(page).not_to have_button("Choose #{hidden.name}")
        expect(page).not_to have_button("Choose #{unengaged.name}")
        click_button "Choose #{player.name}"
      end
      expect(page).to have_css(".draft-selected", text: player.name)
      fill_in "Your message", with: "A quick pick for the win!"
      click_button "Save draft"
      expect(ace.shout_out_drafts.find_by!(message: "A quick pick for the win!").target).to eq(player)
    end

    it "updates a feed-style preview when a target is chosen" do
      other = create(:player, first_name: "Jalen", last_name: "Williams")
      ace.engagements.follow.create!(engageable: player)
      ace.engagements.follow.create!(engageable: other)
      visit new_shout_out_draft_path
      within(".draft-engaged-players") { click_button "Choose #{player.name}" }

      within("#draft-preview-card") do
        expect(page).to have_css(".shout-out-target[data-entity='player'] .shout-out-target-name", text: player.name)
        expect(page).to have_css(".entity-avatar[data-entity='player']")
        expect(page).to have_css(".shout-out-byline .ace-display-name", text: ace.public_name)
        expect(page).to have_css(".shout-out-reaction[disabled]", count: 3)
      end
      within(".draft-engaged-players") { click_button "Choose #{other.name}" }
      expect(page).to have_css("#draft-preview-card .shout-out-target", count: 1)
      expect(page).to have_css("#draft-preview-card .shout-out-target-name", text: other.name)
      fill_in "Your message", with: "This looks like the feed!"
      expect(page).to have_css("#draft-preview-card .shout-out-message", text: "This looks like the feed!")
    end

    it "counts emoji as single characters without imposing a message limit" do
      edit_draft
      fill_in "Your message", with: "\u00A0#{'👏' * 200}\u00A0"
      expect(page).to have_css(count, text: "200 characters")
      expect(page).to have_button("Save draft", disabled: false)
      fill_in "Your message", with: "👏" * 201
      expect(page).to have_css(count, text: "201 characters")
      expect(page).to have_button("Save draft", disabled: false)
    end

    it "saves an edit with the next lock version" do
      draft = edit_draft
      fill_in "Your message", with: "Huge fourth quarter!"
      click_button "Save draft"
      expect(page).to have_content("Draft saved. Only you can see it.")
      expect(page).to have_css('input[name="shout_out_draft[lock_version]"][value="1"]', visible: false)
      expect(draft.reload.message).to eq("Huge fourth quarter!")
    end

    it "lists and deletes drafts" do
      edit_draft
      click_link "My drafts"
      expect(page).to have_css(".draft-card", text: "What a finish!")
      click_button "Delete draft"
      expect(page).to have_content("No drafts yet.")
      expect(ace.shout_out_drafts.reload).to be_empty
    end
  end

  it "prefills an entity from its page and shows server validation errors without losing text" do
    sign_in create(:ace)
    team = create(:team, territory: "New York", mascot: "Knicks")
    visit team_path(team)
    click_link "Write a shout-out draft"
    expect(page).to have_css(".draft-selected", text: team.name)
    fill_in "Your message", with: "See example.com for highlights"
    click_button "Save draft"
    expect(page).to have_css('[role="alert"]', text: "cannot include links or web addresses")
    expect(page).to have_field("Your message", with: "See example.com for highlights")
    expect(page).to have_css(".draft-selected", text: team.name)
    expect(ShoutOutDraft.count).to eq(0)
  end
end
