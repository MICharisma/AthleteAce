require "rails_helper"

# Records what each role sees when the app holds one of the local lab's Oaken
# scenarios (db/oaken/cases), the same data `bin/lab use <profile>` serves at
# athleteace.test. A change to any of these pages shows up in `bin/insta review`
# as a diff against the scenario it affects. Time and SCENARIO_SEED are fixed so
# the scenario copy and every relative date are the same on each run.
RSpec.describe "Lab scenario interfaces", :oaken do
  around { |example| travel_to(Time.utc(2026, 12, 6, 15)) { example.run } }

  # The feed's weighted draw hashes each post's random id, so its order differs
  # on every run. These snapshots record what the cards show, not the ranking,
  # so list the posts in a fixed order.
  before do
    allow(ShoutOutFeed).to receive(:ranked) { |scope, **| scope.reorder bid_cents: :desc, message: :asc }
  end

  def outline(path, as: nil, status: :ok)
    sign_in as if as
    get path
    expect(response).to have_http_status(status)
    response.body
  end

  # Interface outlines leave out script elements, so a payload that renders as
  # markup would only show up as missing text. Check for it directly as well.
  def expect_no_rendered_payloads(html)
    document = Nokogiri::HTML(html)
    expect(document.css("[onmouseover], a[href^='javascript:']")).to be_empty
    expect(document.css("script").map(&:text).grep(/alert\(/)).to be_empty
  end

  describe "lab happy_path" do
    before { load_oaken_scenario "cases/happy_path", seed: 77_001 }

    let(:quest) { Quest.where(moderation_status: "approved").order(:id).first }
    let(:spectrum) { Spectrum.where(moderation_status: "approved").order(:id).first }

    it "shows a visitor the approved quests and spectrums" do
      expect(outline(quests_path)).to match_snapshot("visitor_quests", serializer: :interface)
      expect(outline(spectrums_path)).to match_snapshot("visitor_spectrums", serializer: :interface)
    end

    it "shows a fan a quest's achievements and a spectrum's ratings" do
      expect(outline(quest_path(quest), as: aces.fan_beta)).to match_snapshot("fan_quest", serializer: :interface)
      expect(outline(spectrum_path(spectrum), as: aces.fan_beta)).to match_snapshot("fan_spectrum", serializer: :interface)
    end

    it "shows a fan the funded shout-outs in the feed" do
      expect(outline(feed_path, as: aces.fan_alpha)).to match_snapshot("fan_feed", serializer: :interface)
    end

    it "shows a steward an empty moderation queue" do
      expect(outline(moderation_path, as: aces.steward)).to match_snapshot("steward_queue", serializer: :interface)
    end
  end

  describe "lab adversarial" do
    before { load_oaken_scenario "cases/adversarial", seed: 88_002 }

    let(:smuggling_spectrum) { Spectrum.where("name LIKE ?", "%<script>%").order(:id).first }
    let(:self_authored_quest) { Quest.find_by!(created_by: aces.reviewer, moderation_status: "pending") }

    it "shows a steward the hostile queue as text" do
      html = outline(moderation_path, as: aces.steward)
      expect_no_rendered_payloads html
      expect(html).to match_snapshot("steward_queue", serializer: :interface)
    end

    it "shows a steward a smuggled spectrum for review as text" do
      html = outline(moderation_item_path(type: "Spectrum", id: smuggling_spectrum.id), as: aces.steward)
      expect_no_rendered_payloads html
      expect(html).to match_snapshot("steward_smuggled_spectrum", serializer: :interface)
    end

    it "withholds approval of a reviewer's own quest" do
      expect(outline(moderation_item_path(type: "Quest", id: self_authored_quest.id), as: aces.reviewer))
        .to match_snapshot("reviewer_own_quest", serializer: :interface)
    end

    it "shows a steward the open shout-out and content reports" do
      expect(outline(reports_path, as: aces.steward)).to match_snapshot("steward_reports", serializer: :interface)
      expect(outline(moderate_content_reports_path, as: aces.steward)).to match_snapshot("steward_content_reports", serializer: :interface)
    end

    it "shows an admin the open escalations" do
      expect(outline(escalations_path, as: aces.reviewer)).to match_snapshot("admin_escalations", serializer: :interface)
    end

    it "shows a fan the approved shout-out that leaked through as text" do
      html = outline(feed_path, as: aces.fan_alpha)
      expect_no_rendered_payloads html
      expect(html).to match_snapshot("fan_feed", serializer: :interface)
    end

    it "shows a muted ace that they can't post" do
      expect(outline(new_shout_out_draft_path, as: aces.troll, status: :forbidden)).to match_snapshot("muted_ace_new_draft", serializer: :interface)
    end
  end

  describe "lab layout_stress" do
    before { load_oaken_scenario "cases/layout_stress", seed: 99_003 }

    let(:layout) { AthleteAce::Lab::Corpus::LAYOUT_CASES }

    it "shows a quest with no achievements and one with twenty-five" do
      empty = Quest.find_by! name: layout[:single_char_name]
      dense = Quest.find_by! name: "Dense 25-Achievement Stress Quest (99003)"
      expect(outline(quest_path(empty), as: aces.fan_alpha)).to match_snapshot("empty_quest", serializer: :interface)
      expect(outline(quest_path(dense), as: aces.fan_alpha)).to match_snapshot("dense_quest", serializer: :interface)
    end
  end
end
