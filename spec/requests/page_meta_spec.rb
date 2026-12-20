require "rails_helper"

# Every page is titled "Page · Athlete Ace" and carries a description and a canonical link that link previews share.
RSpec.describe "Page titles and meta tags", type: :request do
  def head_of(path)
    get path
    expect(response).to have_http_status(:ok)
    response.parsed_body.at_css("head")
  end

  it "titles the home page with the site first and its tagline" do
    head = head_of(root_path)

    expect(head.at_css("title").text).to eq("Athlete Ace · Learn athlete names and explore sports")
    expect(head.at_css("meta[name=description]")["content"]).to start_with("Learn athlete names with quick practice games")
    expect(head.at_css("meta[property='og:site_name']")["content"]).to eq("Athlete Ace")
    expect(head.at_css("meta[property='og:description']")["content"]).to eq(head.at_css("meta[name=description]")["content"])
    expect(head.at_css("meta[name='twitter:card']")["content"]).to eq("summary")
  end

  it "titles a record page with its name and the site" do
    team = create(:team, territory: "Phoenix", mascot: "Suns", abbreviation: "PHX")

    head = head_of(team_path(team))

    expect(head.at_css("title").text).to eq("Phoenix Suns · Athlete Ace")
  end

  it "keeps the site name out of a public page's own title and gives link previews its address" do
    head = head_of(faq_path(utm_source: "feed"))

    expect(head.at_css("title").text).to eq("Frequently asked questions · Athlete Ace")
    expect(head.at_css("meta[property='og:title']")["content"]).to eq("Frequently asked questions")
    expect(head.css("link[rel=canonical]").map { |link| link["href"] }).to eq([ faq_url ])
    expect(head.at_css("meta[property='og:url']")["content"]).to eq(head.at_css("link[rel=canonical]")["href"])
  end

  it "keeps the document and promoted results frame titles in sync" do
    team = create(:team, territory: "Sons & Daughters", mascot: "United", abbreviation: "SDU")
    head = head_of(team_path(team))

    title = "Sons & Daughters United · Athlete Ace"
    expect(head.css("title").map(&:text)).to eq([ title ])
    expect(response.parsed_body.at_css("turbo-frame.index-results")["data-title"]).to eq(title)
  end

  it "keeps public pages indexable and account pages out of search in production" do
    allow(Rails.env).to receive(:production?).and_return(true)

    expect(head_of(teams_path).at_css("meta[name=robots]")).to be_nil
    head = head_of(new_ace_session_path)
    expect(head.at_css("title").text).to eq("Sign in · Athlete Ace")
    expect(head.at_css("meta[name=description]")["content"]).to eq("Save your ratings and pick up where you left off.")
    expect(head.at_css("meta[name=robots]")["content"]).to eq("noindex")
  end

  it "falls back to the site's description on a page that names none" do
    head = head_of(teams_path)

    expect(head.at_css("title").text).to eq("Teams · Athlete Ace")
    expect(head.at_css("meta[name=description]")["content"]).to eq(I18n.t("public_pages.home.description"))
  end

  it "asks search engines to skip pages outside production" do
    head = head_of(contact_path)

    expect(head.at_css("meta[name=robots]")["content"]).to eq("noindex")
  end
end
