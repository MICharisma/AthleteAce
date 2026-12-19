require 'rails_helper'

RSpec.describe "Ratings", type: :request do
  let(:ace) { create(:ace) }
  let(:player) { create(:player) }
  let(:spectrum) { create(:spectrum) }

  before { sign_in ace }

  it "identifies a rated division in the history, spectrum, details and editor" do
    division = create(:division)
    rating = create(:rating, ace: ace, rated: division, spectrum: spectrum)
    [ ratings_path, spectrum_path(spectrum), rating_path(rating), edit_rating_path(rating) ].each do |path|
      get path
      target = Nokogiri::HTML(response.body).at_css("main a[href='#{division_path(division)}']")
      expect(target&.text).to eq(division.name)
    end
  end

  it "publishes the numeric score and queues only the note" do
    post player_ratings_path(player), params: { rating: { spectrum_id: spectrum.id, value: 320, notes: "Sharp passing" } }
    rating = ace.ratings.active.sole
    reviewer = create(:ace, role: "moderator")
    expect(MixingBoard::Queue.call(actor: reviewer)).to include(rating)
    expect(rating.value).to eq(320)
    expect(MixingBoard::Decision.where(subject: rating, actor_kind: "rule").sole.policy_version).to eq("numeric")
    sign_in create(:ace)
    get rating_path(rating)
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("Sharp passing")
    sign_in reviewer
    patch moderation_item_path(type: "Rating", id: rating.id), params: { decision: "approve", revision: 1, status: "pending" }
    expect(rating.reload.moderation_status).to eq("approved")
  end

  describe "POST /players/:player_id/ratings" do
    it "rates the player from the URL using the form's fields" do
      post player_ratings_path(player), params: { rating: { spectrum_id: spectrum.id, value: 500, notes: "Solid" } }

      expect(response).to redirect_to(player_path(player))
      rating = ace.ratings.active.sole
      expect(rating).to have_attributes(rated: player, spectrum: spectrum, value: 500, notes: "Solid")
    end

    it "ignores a rated smuggled in through the params" do
      post player_ratings_path(player), params: { rating: { spectrum_id: spectrum.id, value: 500, rated_type: "Ace", rated_id: ace.id } }

      expect(ace.ratings.active.sole.rated).to eq(player)
      expect(ace.ratings.active.sole.moderation_status).to eq("approved")
    end

    it "archives the previous rating on the same spectrum" do
      post player_ratings_path(player), params: { rating: { spectrum_id: spectrum.id, value: 100 } }
      post player_ratings_path(player), params: { rating: { spectrum_id: spectrum.id, value: 90 } }

      expect(ace.ratings.active.pluck(:value)).to eq([90])
      expect(ace.ratings.archived.pluck(:value)).to eq([100])
      events = Ahoy::Event.where(name: "rating_saved", user: ace)
      expect(events.map(&:properties)).to match_array(
        ace.ratings.map { |rating| { "rating_id" => rating.id, "rated_type" => "Player" } }
      )
    end

    it "answers the slider's JSON requests" do
      post player_ratings_path(player), params: { rating: { spectrum_id: spectrum.id, value: 300 } }, as: :json

      expect(response).to have_http_status(:created)
      expect(response.parsed_body.dig("rating", "value")).to eq(300)
    end

    it "shows validation errors instead of exception messages" do
      post player_ratings_path(player), params: { rating: { spectrum_id: spectrum.id, value: 99_999 } }, as: :json

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body["errors"]).to eq(["Value must be less than or equal to 500"])
    end

    it "keeps one version when an identical save is retried after its response is lost" do
      attributes = { rating: { spectrum_id: spectrum.id, value: 43 } }
      post player_ratings_path(player), params: attributes, as: :json
      original_id = response.parsed_body.dig("rating", "id")
      post player_ratings_path(player), params: attributes, as: :json

      expect(response).to have_http_status(:created)
      expect(response.parsed_body.dig("rating", "id")).to eq(original_id)
      expect(ace.ratings.count).to eq(1)
      expect(ace.ratings.active.sole.value).to eq(43)
      expect(Ahoy::Event.where(name: "rating_saved", user: ace).sole.properties["rating_id"]).to eq(original_id)
    end

    it "re-renders the form when the rating is invalid" do
      post player_ratings_path(player), params: { rating: { spectrum_id: spectrum.id, value: 99_999 } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Value must be less than or equal to 500")
      form = Nokogiri::HTML(response.body).at_css("form[action='#{player_ratings_path(player)}']")
      expect(form.at_css("input[name='rating[spectrum_id]']")["value"]).to eq(spectrum.id)
      expect(ace.ratings).to be_empty
    end
  end

  describe "PATCH /ratings/:id" do
    let!(:rating) { create(:rating, ace: ace, rated: player, spectrum: spectrum, value: 100) }

    it "replaces the rating, keeping its rated and spectrum" do
      patch rating_path(rating), params: { rating: { spectrum_id: spectrum.id, value: 70 } }

      expect(response).to redirect_to(player_path(player))
      expect(rating.reload).to be_archived
      expect(ace.ratings.active.sole).to have_attributes(rated: player, spectrum: spectrum, value: 70)
    end

    it "keeps the original rating when the new value is invalid" do
      patch rating_path(rating), params: { rating: { spectrum_id: spectrum.id, value: 99_999 } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(rating.reload).not_to be_archived
      expect(ace.ratings.count).to eq(1)
    end

    it "doesn't let aces change other aces' ratings" do
      someone_elses = create(:rating, rated: player, spectrum: spectrum, value: 100)

      patch rating_path(someone_elses), params: { rating: { value: 70 } }

      expect(response).to redirect_to(ratings_path)
      expect(someone_elses.reload.value).to eq(100)
      expect(someone_elses).not_to be_archived
    end
  end
end

RSpec.describe "Shared rating rows", type: :request do
  let(:ace) { create(:ace) }
  let(:player) { create(:player) }
  let(:spectrum) { create(:familiarity) }
  let(:stream_headers) { { "Accept" => "text/vnd.turbo-stream.html" } }

  def document
    Nokogiri::HTML response.body
  end

  it "shows your own exact value and averages only active ratings" do
    sign_in ace
    create(:rating, ace: ace, rated: player, spectrum: spectrum, value: 43)
    create(:rating, rated: player, spectrum: spectrum, value: 17)
    create(:rating, rated: player, spectrum: spectrum, value: -90, archived: true)

    get player_path(player)

    expect(document.at_css(".rating-slider-input")["value"]).to eq("43")
    expect(document.at_css(".slider-value").text).to eq("43")
    expect(document.at_css(".rating-summary").text.squish).to eq("Aces average 30 2 ratings")
    expect(document.at_css(".average-marker")["style"].delete_prefix("left: ").to_f).to be_within(0.0001).of(21.6667)
    definition = JSON.parse(document.at_css(".rating-slider-instance")["data-dimension"])
    expect(definition).to include("minimum" => Rating::SCALE.minimum, "maximum" => Rating::SCALE.maximum,
      "coarse_step" => 10, "fine_step" => 1, "neutral_value" => 0,
      "low_label" => spectrum.low_label, "high_label" => spectrum.high_label)
  end

  it "never shows another ace's rating as yours and distinguishes an unrated zero" do
    sign_in ace
    create(:rating, rated: player, spectrum: spectrum, value: 80)
    get player_path(player)
    expect(document.at_css(".slider-value").text).to eq("Not rated")
    expect(document.at_css(".rating-slider-instance")["data-rated"]).to eq("false")

    create(:rating, ace: ace, rated: player, spectrum: spectrum, value: 0)
    get player_path(player)
    expect(document.at_css(".slider-value").text).to eq("0")
    expect(document.at_css(".rating-slider-instance")["data-rated"]).to eq("true")
  end

  it "keeps each selected spectrum's score and average separate on a Turbo refresh" do
    sign_in ace
    skill = create(:skill)
    create(:rating, ace: ace, rated: player, spectrum: spectrum, value: 0)
    create(:rating, rated: player, spectrum: spectrum, value: 50)
    create(:rating, rated: player, spectrum: skill, value: -20)
    create(:rating, ace: ace, rated: player, spectrum: skill, value: 100, archived: true)

    get for_spectrums_player_ratings_path(player), params: { spectrum_ids: [ skill.id, spectrum.id ] }, headers: stream_headers

    rows = document.css(".rating-slider-instance").map do |row|
      [ row["data-spectrum-id"], row.at_css(".slider-value").text, row.at_css(".rating-summary").text.squish ]
    end
    expect(rows).to eq([
      [ spectrum.id, "0", "Aces average 25 2 ratings" ],
      [ skill.id, "Not rated", "Aces average -20 1 rating" ]
    ])
  end

  it "replaces the row with the saved value and recomputed average without counting the archived version" do
    sign_in ace
    original = create(:rating, ace: ace, rated: player, spectrum: spectrum, value: 10)
    create(:rating, rated: player, spectrum: spectrum, value: 30)

    post player_ratings_path(player), params: { rating: { spectrum_id: spectrum.id, value: 50 } }, headers: stream_headers

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/vnd.turbo-stream.html")
    expect(document.at_css("turbo-stream")["target"]).to eq("rating_spectrum_#{spectrum.id}_player_#{player.id}")
    expect(document.at_css(".slider-value").text).to eq("50")
    expect(document.at_css(".rating-summary").text.squish).to eq("Aces average 40 2 ratings")
    expect(document.at_css(".status-indicator").text).to eq("Saved")
    expect(original.reload).to be_archived
  end

  it "returns public averages as read-only rows without exposing personal JSON ratings" do
    create(:rating, rated: player, spectrum: spectrum, value: 20)
    get for_spectrums_player_ratings_path(player), params: { spectrum_ids: spectrum.id.to_s }, headers: stream_headers

    expect(response).to have_http_status(:ok)
    expect(document.at_css("turbo-stream")["target"]).to eq("rating_rows_player_#{player.id}")
    expect(document.at_css(".rating-summary").text.squish).to eq("Aces average 20 1 rating")
    expect(document.at_css(".rating-slider-input")).to have_attribute("disabled")
    expect(document.at_css(".slider-value").text).to eq("Not rated")

    get for_spectrums_player_ratings_path(player), params: { spectrum_ids: spectrum.id.to_s }, as: :json
    expect(response.parsed_body).to eq("ratings" => {})
    post player_ratings_path(player), params: { rating: { spectrum_id: spectrum.id, value: 40 } }
    expect(response).to redirect_to(new_ace_session_path)
    expect(player.ratings.active.count).to eq(1)
  end

  it "renders an empty selection rather than keeping obsolete rows" do
    sign_in ace
    get for_spectrums_player_ratings_path(player), params: { spectrum_ids: "" }, headers: stream_headers

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Select a spectrum")
    expect(response.body).not_to include("rating-slider-input")
  end
end

RSpec.describe "Floating dimension picker", type: :request do
  let(:ace) { create(:ace) }
  let!(:spectrum) { create(:familiarity) }
  let!(:player) { create(:player) }
  let(:team) { player.team }
  let!(:division) do
    conference = create(:conference, league: team.league)
    create(:division, conference: conference, league: team.league).tap { |div| create(:membership, team: team, division: div) }
  end
  let!(:quest) { create(:quest) }
  let!(:goal) { ace.adopt_quest(quest) }

  before { sign_in ace }

  it "renders only on pages with rating sliders, even when no dimensions are selected" do
    [
      player_path(player),
      players_path,
      teams_path,
      team_path(team, tab: "ratings"),
      divisions_path
    ].each do |path|
      get path
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.at_css("#spectrum-picker")).to be_present, "expected #spectrum-picker on #{path}"
    end

    [
      team_path(team),
      team_path(team, tab: "roster"),
      team_path(team, tab: "staff"),
      division_path(division),
      quest_path(quest),
      goal_path(goal),
      strength_path,
      spectrums_path,
      new_player_rating_path(player)
    ].each do |path|
      get path
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.at_css("#spectrum-picker")).to be_nil, "expected no #spectrum-picker on #{path}"
    end

    patch spectrum_preference_path, params: { spectrum_ids: [], multiple: false }, as: :json
    expect(response).to have_http_status(:no_content)

    [ player_path(player), teams_path ].each do |path|
      get path
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.at_css("#spectrum-picker")).to be_present, "expected #spectrum-picker on #{path} after clearing selection"
    end
  end
end
