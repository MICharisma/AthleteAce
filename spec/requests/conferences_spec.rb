require "rails_helper"

RSpec.describe "Conferences", type: :request do
  let(:document) { Nokogiri::HTML(response.body) }
  let(:conference) { create :conference }

  def join(team, conference, **attributes)
    create :membership, team: team, division: nil, conference: conference, league: conference.league, **attributes
  end

  it "shows a small logo for each of a conference's teams" do
    zebras = create :team, league: conference.league, territory: "Zurich", mascot: "Zebras", logo_url: "https://example.test/zebras.png"
    ants = create :team, league: conference.league, territory: "Austin", mascot: "Ants", logo_url: nil
    past = create :team, league: conference.league, territory: "Boise", mascot: "Bygones"
    join zebras, conference
    join ants, conference
    join past, conference, active: false, end_date: 1.month.ago

    get conferences_path

    links = document.css("#conference_#{conference.id} .team-logos a")
    expect(links.pluck("aria-label")).to eq [ ants.name, zebras.name ]
    expect(links.pluck("href")).to eq [ team_path(ants), team_path(zebras) ]
    expect(links.last.at_css("img")["src"]).to eq zebras.logo_url
    expect(links.first.at_css("img")).to be_nil
    expect(links.first.text).to eq "AA"
  end

  it "leaves the logos out for a conference without teams" do
    conference
    get conferences_path
    expect(document.at_css("#conference_#{conference.id}")).to be_present
    expect(document.at_css(".team-logos")).to be_nil
  end

  it "asks for logos once however many teams there are" do
    add_team = -> { join create(:team, league: conference.league), conference }
    logo_queries = lambda do
      queries = []
      counter = ->(event) { queries << event.payload[:sql] if event.payload[:sql].include?('FROM "logos"') }
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { get conferences_path }
      queries.size
    end
    add_team.call
    first = logo_queries.call
    3.times { add_team.call }
    expect(logo_queries.call).to eq first
  end
end
