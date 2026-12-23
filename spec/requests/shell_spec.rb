require "rails_helper"

RSpec.describe "Application shell", type: :request do
  def document
    Nokogiri::HTML(response.body)
  end

  def side_labels
    document.css('[aria-label="Switch sides"] a').map { |link| link["aria-label"] }
  end

  it "introduces Athlete Ace to signed-out visitors" do
    get root_path
    expect(response).to have_http_status(:ok)
    expect(document.at_css("h1").text).to eq("Get to know the players.")
    expect(document.at_css("main a[href='#{feed_path}']").text.strip).to eq("Read the feed")
  end

  it "offers direct catalog links on the visitor home without opening the Feed rail" do
    get root_path

    expect(document.at_css("#side-navigation")).to be_nil
    shortcuts = document.css("main nav[aria-label='Sports catalog'] a").map { |link| link["href"] }
    expect(shortcuts).to eq([ players_path, teams_path, leagues_path, stadiums_path, sports_path ])
    expect(document.at_css("main a[href='#{tier_lists_path}']")).to be_present
    expect(document.at_css("main a[href='#{shout_out_leaderboard_path}']")).to be_present
  end

  it "offers the same ways to try Athlete Ace from the welcome page and the FAQ" do
    [ root_path, faq_path ].each do |path|
      get path
      expect(response).to have_http_status(:ok)
      expect(document.at_css("main a[href='#{play_preview_path}']").text.strip).to eq("Try one question")
      expect(document.at_css("main a[href='#{browse_path}']").text.strip).to eq("Browse sports")
      expect(document.at_css("main footer a[href='#{contact_path}']").text).to eq("Contact")
    end
  end

  it "keeps a dedicated contact destination for content requests from profiles and posts" do
    get contact_path
    section = document.at_css("#content-requests")
    expect(section.at_css("h2").text).to eq("Corrections, takedowns, and opt-outs")
    expect(CGI.unescape(section.at_css("a")["href"])).to eq("mailto:mike@micharisma.com?subject=Athlete Ace content request")
  end

  it "keeps Feed and Play preview available without an account" do
    get feed_path
    expect(document.at_css("body")["data-side"]).to eq("feed")
    expect(side_labels).to eq(%w[Play Feed])
    expect(response.body).to include("Preview", "Reading is open to everyone", "No shout-outs yet.")
  end

  it "opens the stadium at home for every signed-in ace, beside only the sides they can use" do
    { create(:ace) => %w[Play Feed], create(:ace, role: "moderator") => %w[Play Feed Moderate],
      create(:ace, :admin) => %w[Play Feed Moderate Admin] }.each do |ace, sides|
      sign_in ace
      get root_path
      expect(response).to have_http_status(:ok)
      expect(document.at_css("main .signal-chain-scene h1").text).to eq("Field")
      expect(document.at_css("#side-navigation")).to be_nil
      expect(side_labels).to eq(sides)
      expect(document.css('[aria-label="Switch sides"] [aria-current]')).to be_empty
    end
  end

  it "does not expose privileged sides through parameters" do
    sign_in create(:ace)
    get browse_path, params: { side: "admin" }
    expect(side_labels).to eq(%w[Play Feed])
    expect(document.at_css("body")["data-side"]).to eq("play")
    expect(response.body).not_to include(admin_path + '"', moderation_path + '"')
  end

  it "remembers a moderator's side on shared pages, even after a stop at home" do
    sign_in create(:ace, role: "moderator")
    player = create(:player, first_name: "Jalen", last_name: "Brunson")
    { moderation_path => "mod", feed_path => "feed", strength_path => "play" }.each do |path, side|
      get path
      get root_path
      get player_path(player)
      expect(document.at_css("body")["data-side"]).to eq(side)
    end
  end

  it "keeps JSON and Turbo Frame requests from replacing the saved side" do
    sign_in create(:ace, role: "moderator")
    get moderation_path
    get strength_path, headers: { "Turbo-Frame" => "practice" }
    get players_path
    expect(document.at_css("body")["data-side"]).to eq("mod")
    get game_attempts_path(format: :json)
    get players_path
    expect(document.at_css("body")["data-side"]).to eq("mod")
  end

  it "gates Admin and shows real application totals to admins" do
    admin = create(:ace, :admin)
    create(:player)
    sign_in admin
    get admin_path
    expect(side_labels).to eq(%w[Play Feed Moderate Admin])
    expect(document.at_css('[aria-label="Application totals"]').text).to include("Aces", "Players", "Teams", "Waiting review")
    get browse_path, params: { section: "content", side: "admin" }
    expect(document.at_css("body")["data-side"]).to eq("admin")
    expect(document.css(".shell-browse-link").map { |link| link.text.squish }).to include("Quests", "Spectrums")
    sign_out admin
    sign_in create(:ace, role: "moderator")
    get admin_path
    expect(response).to redirect_to(root_path)
    expect(response.body).not_to include("Application totals")
    sign_out :ace
    get admin_path
    expect(response).to redirect_to(new_ace_session_path)
  end

  it "counts only reviewable pending items in the Moderate badge" do
    reviewer = create(:ace, role: "moderator")
    author = create(:ace)
    create(:quest, created_by: author)
    create(:spectrum, created_by: author)
    own = create(:quest, created_by: reviewer)
    sign_in reviewer
    get feed_path
    badge = document.at_css('[aria-label="Switch sides"] [data-side="mod"] .shell-badge')
    expect(badge.text).to eq("2")
    expect(badge["aria-label"]).to eq("2 submissions waiting")
    Quest.where.not(id: own.id).update_all(moderation_status: "approved")
    Spectrum.update_all(moderation_status: "approved")
    get feed_path
    expect(document.at_css('[aria-label="Switch sides"] [data-side="mod"] .shell-badge')).to be_nil
  end

  it "stores a signed-in ace's theme without changing another account or accepting roles" do
    ace = create(:ace)
    other = create(:ace)
    sign_in ace
    patch theme_preference_path, params: { theme: "dark", ace_id: other.id, role: "admin" }, headers: { "Referer" => strength_url }
    expect(response).to redirect_to(strength_path)
    expect(ace.reload.theme).to eq("dark")
    expect(ace).not_to be_admin
    expect(other.reload.theme).to eq("system")
    get feed_path
    expect(document.at_css("html")["data-theme"]).to eq("dark")
    patch theme_preference_path, params: { theme: "untrusted" }
    expect(response).to have_http_status(:unprocessable_content)
    expect(ace.reload.theme).to eq("dark")
  end

  it "stores a visitor's theme in a cookie and keeps it separate from account preferences" do
    patch theme_preference_path, params: { theme: "light" }
    expect(response).to have_http_status(:see_other)
    get feed_path
    expect(document.at_css("html")["data-theme"]).to eq("light")
    ace = create(:ace, theme: "dark")
    sign_in ace
    get feed_path
    expect(document.at_css("html")["data-theme"]).to eq("dark")
    sign_out ace
    get feed_path
    expect(document.at_css("html")["data-theme"]).to eq("light")
  end

  it "keeps a saved shared-page destination through sign-in" do
    ace = create(:ace)
    player = create(:player)
    get player_path(player)
    post ace_session_path, params: { ace: { email: ace.email, password: "password123" } }
    expect(response).to redirect_to(player_path(player))
  end

  [ "/playbooks/mine", "/saved" ].each do |path|
    it "keeps the shell linked to Athlete Ace when #{path} renders inside a mounted engine" do
      sign_in create(:ace)
      get path, params: { side: "play" }
      expect(response).to have_http_status(:ok)
      expect(document.at_css(".ace-brand")["href"]).to eq("/")
      expect(document.at_css(".shell-search-toggle")["href"]).to eq("/search?side=play")
      expect(document.at_css("#shell-search form")["action"]).to eq("/search")
      expect(document.css("#shell-account a").map { it["href"] }).to include("/profile", "/saved/", "/ratings")
      expect(document.css("#shell-account form").map { it["action"] }).to include("/aces/sign_out", "/theme_preference")
      expect(document.at_css(".shell-play-actions form")["action"]).to eq("/play/quick")
    end
  end
end
