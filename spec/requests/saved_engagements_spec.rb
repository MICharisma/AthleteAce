require "rails_helper"

RSpec.describe "Saved engagements" do
  let(:ace) { create(:ace) }
  let(:player) { create(:player, first_name: "Jalen", last_name: "Brunson") }
  let(:headers) { { "Accept" => "text/vnd.turbo-stream.html" } }

  before { sign_in ace }

  it "stores each mark under the signed-in account and lists it on Saved" do
    other = create(:ace)
    %w[bookmark favorite follow hide].each do |kind|
      post "/saved", params: { engageable_type: "Player", engageable_id: player.id, kind: kind, actor_id: other.id }, headers: headers
      expect(response).to have_http_status(:ok)
    end

    expect(ace.engagements.where(engageable: player).pluck(:kind)).to match_array(%w[bookmark favorite follow hide])
    expect(other.engagements).to be_empty

    get "/saved", params: { kind: "bookmark", type: "Player", q: "Brunson" }
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css(".engagements-saved-name").map(&:text)).to eq([player.name])
    expect(response.parsed_body.at_css("a.ace-brand")["href"]).to eq("/")
    expect(response.parsed_body.at_css(".shell-account-links a[href='/profile']")).to be_present
  end

  it "hides a player only in the marking account's browse list and accepts unhide from Saved" do
    player_url = Rails.application.routes.url_helpers.player_path(player)
    post "/saved", params: { engageable_type: "Player", engageable_id: player.id, kind: "hide" }, headers: headers
    hidden = ace.engagements.hide.sole

    get "/players"
    expect(response.parsed_body.at_css("#players a[href='#{player_url}']")).to be_nil

    delete "/saved/#{hidden.id}", headers: headers.merge("HTTP_REFERER" => "http://www.example.com/saved?kind=hide")
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('action="refresh"')
    get "/players"
    expect(response.parsed_body.at_css("#players a[href='#{player_url}']")).to be_present

    sign_in create(:ace)
    ace.engagements.hide.create!(engageable: player)
    get "/players"
    expect(response.parsed_body.at_css("#players a[href='#{player_url}']")).to be_present
  end

  it "supports bookmark, favorite, follow, and hide on Quests and Achievements, filters /saved, and preserves moderation" do
    other = create(:ace)
    quest = create(:quest, name: "Pacific Division Sprint")
    achievement = create(:achievement, name: "Know the Pacific Roster", target: create(:team))
    pending_quest = create(:quest, created_by: other, name: "Pending Quest")
    pending_achievement = create(:achievement, created_by: other, name: "Pending Achievement")

    expect(Quest.visible_to(ace)).to include(quest)
    expect(Quest.visible_to(ace)).not_to include(pending_quest)
    expect(Achievement.visible_to(ace)).to include(achievement)
    expect(Achievement.visible_to(ace)).not_to include(pending_achievement)

    [ quest, achievement ].each do |record|
      %w[bookmark favorite follow hide].each do |kind|
        post "/saved", params: { engageable_type: record.class.name, engageable_id: record.id, kind: kind }, headers: headers
        expect(response).to have_http_status(:ok)
      end
      expect(ace.engagements.where(engageable: record).pluck(:kind)).to match_array(%w[bookmark favorite follow hide])
    end

    get "/saved", params: { kind: "bookmark", type: "Quest" }
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css(".engagements-saved-name").map(&:text)).to eq([ quest.name ])

    get "/saved", params: { kind: "favorite", type: "Achievement" }
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.css(".engagements-saved-name").map(&:text)).to eq([ achievement.name ])

    get "/profile"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(quest.name, achievement.name)

    get "/quests"
    expect(response.parsed_body.at_css("#quest_#{quest.id}")).to be_nil
    get "/quests/#{quest.id}"
    expect(response).to have_http_status(:ok)

    get "/achievements"
    expect(response.parsed_body.at_css("#achievement_#{achievement.id}")).to be_nil
    get "/achievements/#{achievement.id}"
    expect(response).to have_http_status(:ok)

    sign_in other
    get "/quests"
    expect(response.parsed_body.at_css("#quest_#{quest.id}")).to be_present
    get "/achievements"
    expect(response.parsed_body.at_css("#achievement_#{achievement.id}")).to be_present

    sign_in ace
    hidden_quest = ace.engagements.hide.find_by!(engageable: quest)
    delete "/saved/#{hidden_quest.id}", headers: headers.merge("HTTP_REFERER" => "http://www.example.com/saved?kind=hide")
    expect(response).to have_http_status(:ok)
    get "/quests"
    expect(response.parsed_body.at_css("#quest_#{quest.id}")).to be_present

    hidden_achievement = ace.engagements.hide.find_by!(engageable: achievement)
    delete "/saved/#{hidden_achievement.id}", headers: headers.merge("HTTP_REFERER" => "http://www.example.com/saved?kind=hide")
    expect(response).to have_http_status(:ok)
    get "/achievements"
    expect(response.parsed_body.at_css("#achievement_#{achievement.id}")).to be_present
  end
  it "keeps the search, type and order when switching Saved sections" do
    ace.engagements.create!(engageable: player, kind: "bookmark")
    get "/saved", params: { kind: "bookmark", type: "Player", q: "Brunson", sort: "oldest" }

    tabs = response.parsed_body.css(".engagements-filter-tabs")
    expect(tabs.first.at_css("[aria-current=page]").text).to eq("Saved (1)")
    expect(tabs.last.at_css("[aria-current=page]").text).to include("Player")
    all = tabs.first.at_css("a")
    expect(Rack::Utils.parse_query(URI(all["href"]).query)).to eq("type" => "Player", "q" => "Brunson", "sort" => "oldest")
    expect(response.parsed_body.at_css("select[name=sort] option[selected]")["value"]).to eq("oldest")
  end

  it "pairs scoped practice with only the study action on every study target" do
    conference = create(:conference)
    division = create(:division, conference: conference)
    city = create(:city)

    [
      [ city, { city_id: city.id }, nil ],
      [ conference, { conference_id: conference.id }, conferences_path ],
      [ division, { division_id: division.id }, divisions_path ]
    ].each do |record, scope, back_path|
      get polymorphic_path(record)
      actions = response.parsed_body.at_css(".browse-header .page-actions")
      expect(actions.at_css(".game-button")["href"]).to eq(new_game_round_path(**scope))
      expect(actions.css(".tool-button").map { it["href"] }).to eq(Array(back_path))
      expect(actions.css(".engagements-label").map(&:text)).to eq([ "Add to study list" ])
      expect(actions.at_css("input[name=engageable_id]")["value"]).to eq(record.id.to_s)
    end
  end

  it "keeps study actions on their registered models" do
    conference = create(:conference)
    division = create(:division, conference: conference)
    city = create(:city)

    [city, conference, division].each do |target|
      post "/saved", params: { engageable_type: target.class.name, engageable_id: target.id, kind: "study" }, headers: headers
      expect(response).to have_http_status(:ok)
    end

    post "/saved", params: { engageable_type: "City", engageable_id: city.id, kind: "follow" }, headers: headers
    expect(response).to have_http_status(:unprocessable_content)
    post "/saved", params: { engageable_type: "Player", engageable_id: player.id, kind: "study" }, headers: headers
    expect(response).to have_http_status(:unprocessable_content)
    expect(Engagements::Engagement.new(actor: ace, engageable: player, kind: "study")).to be_invalid
    expect(ace.engagements.by_kind(:study).map(&:engageable)).to match_array([city, conference, division])
  end

  it "only shows the signed-in Ace's study targets and links to scoped practice" do
    city = create(:city, name: "Dallas")
    conference = create(:conference, name: "Atlantic Coast")
    ace.engagements.create!(engageable: city, kind: "study")
    create(:ace).engagements.create!(engageable: conference, kind: "study")

    get city_path(city)
    expect(response.parsed_body.css(".engagements-label").map(&:text)).to include("Remove from study list")

    get strength_path
    section = response.parsed_body.at_css("[aria-labelledby='play-study-title']")
    expect(section.css(".play-quest-name").map { |link| link["href"] }).to eq([new_game_round_path(city_id: city.id)])

    get "/saved", params: { kind: "study" }
    expect(response.parsed_body.css(".engagements-saved-name").map(&:text)).to eq(["Dallas"])

    delete "/saved/#{ace.engagements.by_kind(:study).sole.id}", headers: headers
    expect(response).to have_http_status(:ok)
    expect(ace.engagements.by_kind(:study)).to be_empty
  end
end
