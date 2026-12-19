require "rails_helper"

# Every page is titled "Page · Athlete Ace" and carries a description and a canonical link that link previews share.
RSpec.describe "Page titles and meta tags", type: :request do
  def head_of(path)
    get path
    response.parsed_body.at_css("head")
  end

  it "titles the home page with the site first and its tagline" do
    head = head_of(root_path)

    expect(head.at_css("title").text).to eq("Athlete Ace · Learn athlete names and explore sports")
    expect(head.at_css("meta[name=description]")["content"]).to start_with("Learn athlete names with quick practice games")
  end

  it "titles a record page with its name and the site" do
    team = create(:team, territory: "Phoenix", mascot: "Suns", abbreviation: "PHX")

    head = head_of(team_path(team))

    expect(head.at_css("title").text).to eq("Phoenix Suns · Athlete Ace")
  end

  it "keeps the site name out of a public page's own title and gives link previews its address" do
    head = head_of(faq_path)

    expect(head.at_css("title").text).to eq("Frequently asked questions · Athlete Ace")
    expect(head.at_css("meta[property='og:title']")["content"]).to eq("Frequently asked questions")
    expect(head.at_css("meta[property='og:url']")["content"]).to eq(head.at_css("link[rel=canonical]")["href"])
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
