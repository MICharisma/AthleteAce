require "rails_helper"

RSpec.describe "Navigation" do

  def open_menu(label = "Account menu")
    expect(page).to have_css('[data-controller~="shell"]') {
      page.evaluate_script("!document.documentElement.hasAttribute('data-turbo-preview') && Boolean(window.Stimulus?.getControllerForElementAndIdentifier(document.querySelector('[data-controller~=shell]'), 'shell'))")
    }
    find("button[aria-label='#{label}']").click
    expect(page).to have_css("dialog[open]")
  end

  it "offers the Feed, Play preview, and sign-in from the visitor home page" do
    visit root_path
    expect(page).to have_current_path(root_path)
    expect(page).to have_link("Try one question", href: play_preview_path)
    click_link "Read the feed"
    expect(page).to have_current_path(feed_path)
    within('[aria-label="Switch sides"]') do
      expect(page).to have_link("Play")
      expect(page).to have_link("Feed")
      expect(page).not_to have_link("Moderate")
      expect(page).not_to have_link("Admin")
      expect(page).to have_content(/preview/i)
    end
    expect(page).to have_link("Sign In")
    expect(page).not_to have_link("Sign Up")
    within('[aria-label="Switch sides"]') { click_link "Play" }
    expect(page).to have_current_path(strength_path)
    within('[aria-label="Play navigation"]') { click_link "Browse" }
    expect(page).to have_css("h1", text: /browse/i)
    within("#browse-sports") do
      expect(page).to have_link("Sports")
      click_link "Teams"
    end
    expect(page).to have_current_path(teams_path)
    expect(page).to have_css('body[data-side="play"]')
  end

  it "saves a visitor's appearance without an account" do
    visit feed_path
    open_menu "Appearance"
    expect(page).to have_css("dialog[open]")
    within("dialog[open]") { click_button "Dark" }
    expect(page).to have_css('html[data-theme="dark"]')
    page.refresh
    expect(page).to have_css('html[data-theme="dark"]')
    open_menu "Appearance"
    within("dialog[open]") { click_button "System" }
    expect(page).to have_css('html[data-theme="system"]')
  end

  context "for a signed-in fan" do
    let(:ace) { create(:ace, email: "tess.moreno@example.test") }

    before { sign_in ace }

    it "goes from the stadium to Play and its six tabs" do
      visit root_path
      expect(page).to have_css("h1", text: "Field")
      within('[aria-label="Switch sides"]') { click_link "Play" }
      expect(page).to have_current_path(strength_path)
      within('[aria-label="Play navigation"]') { expect(all("a").map(&:text)).to eq(%w[Home Games Quests History Playbooks Browse]) }
    end

    it "opens an account sheet that returns focus to its button when closed" do
      visit strength_path
      open_menu
      expect(page).to have_css("dialog[open]", text: ace.handle)
      within("dialog[open]") do
        expect(page).to have_link("My ratings")
        expect(page).to have_link("Settings")
        expect(page).to have_link("Begin Quest")
      end
      execute_script("document.querySelector('dialog[open]').close()")
      expect(page).to have_no_css("dialog[open]")
      expect(evaluate_script("document.activeElement.getAttribute('aria-label')")).to eq("Account menu")
    end

    it "saves a chosen theme to the account and keeps it across pages" do
      visit strength_path
      open_menu
      within("dialog[open]") { click_button "Dark" }
      expect(page).to have_css('html[data-theme="dark"]')
      expect(ace.reload.theme).to eq("dark")
      within('[aria-label="Play navigation"]') { click_link "Browse" }
      expect(page).to have_css('html[data-theme="dark"]')
    end

    it "signs out to Feed with the system theme" do
      ace.update!(theme: "dark")
      visit strength_path
      open_menu
      within("dialog[open]") { click_button "Sign Out" }
      expect(page).to have_link("Sign In")
      expect(page).to have_current_path(feed_path)
      expect(page).to have_css('html[data-theme="system"]')
    end
  end

  it "keeps the moderation side on shared pages and exposes its queue and log" do
    reviewer = create(:ace, role: "moderator", email: "sam.carter@example.test")
    player = create(:player, first_name: "Jalen", last_name: "Brunson")
    create(:quest, created_by: create(:ace), name: "Learn the Knicks starting five")
    sign_in reviewer
    visit moderation_path
    expect(page).to have_css("#side-navigation")
    visit player_path(player)
    expect(page).to have_css('body[data-side="mod"]')
    within('[aria-label="Switch sides"]') { click_link "Play" }
    expect(page).to have_current_path(strength_path)
    visit player_path(player)
    expect(page).to have_css('body[data-side="play"]')
    within('[aria-label="Switch sides"]') { click_link "Moderate" }
    within('[aria-label="Moderate navigation"]') { click_link "Decision log" }
    expect(page).to have_current_path(moderation_log_path)
  end

  it "provides admin catalog navigation and remembers the Admin side" do
    sign_in create(:ace, :admin, email: "alex.rivera@example.test")
    visit admin_path
    within('[aria-label="Switch sides"]') { expect(all("a").size).to eq(4) }
    within("#side-navigation") { click_link "Sports data" }
    click_link "Other sports data"
    within("#browse-sports") { click_link "Teams" }
    expect(page).to have_css('body[data-side="admin"]')
    within('[aria-label="Admin navigation"]') { click_link "Content catalog" }
    expect(page).to have_current_path(admin_content_catalog_path)
    expect(page).to have_content("Manage quests, achievements, and rating spectrums.")
    expect(page).to have_css('body[data-side="admin"]')
  end

  it "keeps quest discovery reachable through the account menu" do
    sign_in create(:ace)
    create_list(:quest, 3)
    visit root_path
    open_menu
    within("dialog[open]") { click_link "Begin Quest" }
    expect(page).to have_content("Quest Discovery")
    expect(page).to have_button("Begin Quest")
    expect(page).to have_link("Next Quest")
    expect(page).not_to have_css("dialog[open]")
    first_quest = find(".quest-detail")[:id]
    evaluate_script "document.querySelector('.navigation-container').dataset.mounted = 'yes'"
    click_link "Next Quest"
    expect(page).not_to have_css(".quest-detail##{first_quest}")
    expect(page).to have_css('.navigation-container[data-mounted="yes"]')
    expect(evaluate_script("document.title")).to include(find(".quest-detail h1").text)
  end

  it "filters Saved across both mount paths and opens the player outside the list" do
    ace = create :ace
    player = create :player, first_name: "Jalen", last_name: "Brunson"
    ace.engagements.bookmark.create! engageable: player
    ace.engagements.favorite.create! engageable: create(:team)
    sign_in ace
    visit "/saved"
    evaluate_script "document.querySelector('.navigation-container').dataset.mounted = 'yes'"
    find('.engagements-filter-tabs a[href*="kind=bookmark"]').click
    expect(page).to have_css(".engagements-saved-name", count: 1, text: player.name)
    expect(page).to have_css('.navigation-container[data-mounted="yes"]')
    fill_in "Filter saved items", with: "No matches"
    click_button "Apply"
    expect(page).to have_content("No matching engagements.")
    fill_in "Filter saved items", with: "Brunson"
    click_button "Apply"
    expect(page).to have_css('.navigation-container[data-mounted="yes"]')
    click_link player.name
    expect(page).to have_current_path(player_path(player))
  end

  it "lets a visitor continue with Google immediately after signing out from Feed" do
    ace = create(:ace, email: "google.visitor@example.test", google_uid: "google-uid-nav-1")
    previous_mode = OmniAuth.config.test_mode
    previous_auth = OmniAuth.config.mock_auth[:google_oauth2]
    allow(Rails.application.config.x.google_oauth).to receive(:enabled).and_return(true)
    OmniAuth.config.test_mode = true
    OmniAuth.config.mock_auth[:google_oauth2] = OmniAuth::AuthHash.new(
      provider: "google_oauth2", uid: ace.google_uid,
      info: { email: ace.email, email_verified: true, name: ace.display_name }
    )

    sign_in ace
    visit feed_path
    open_menu
    within("dialog[open]") { click_button "Sign Out" }

    expect(page).to have_current_path(feed_path)
    expect(page).not_to have_css("dialog[open]")
    expect(page).to have_css('button[aria-label="Appearance"][aria-expanded="false"]')
    expect(page).to have_css("button.google-sign-in")

    find("button.google-sign-in").click
    expect(page).to have_css('button[aria-label="Account menu"]')
  ensure
    OmniAuth.config.test_mode = previous_mode
    OmniAuth.config.mock_auth[:google_oauth2] = previous_auth
  end

  it "carries a tapped name into the title of the page it opens, and back" do
    team = create(:team, territory: "Chicago", mascot: "Bulls")
    create(:team, territory: "Chicago", mascot: "Sky")
    visit teams_path
    within("main") { click_link team.name }
    expect(page).to have_css("[data-carried]", count: 1)
    expect(page).to have_css("h1[data-carried]", text: team.name)
    evaluate_script "history.back()"
    expect(page).to have_current_path(teams_path)
    expect(page).to have_css("a[data-carried]", count: 1, text: team.name)
  end
end
