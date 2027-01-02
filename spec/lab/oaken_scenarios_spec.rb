# frozen_string_literal: true

require "rails_helper"
require Rails.root.join("lib/athlete_ace/lab/corpus")
require Rails.root.join("lib/athlete_ace/lab/manager")

RSpec.describe "Local Lab Oaken Scenarios", :oaken do
  describe AthleteAce::Lab::Corpus do
    it "produces deterministic copy per seed and refreshes cleanly with a new seed" do
      first = described_class.new(seed: 101_001)
      replay = described_class.new(seed: 101_001)
      refreshed = described_class.new(seed: 202_002)

      expect(first.quest_title).to eq(replay.quest_title)
      expect(first.shout_out_message("Sample Player")).to eq(replay.shout_out_message("Sample Player"))

      titles_a = Array.new(6) { |i| first.quest_title(offset: i) }
      titles_b = Array.new(6) { |i| refreshed.quest_title(offset: i) }
      expect(titles_a).not_to eq(titles_b)
    end

    it "never emits placeholder lorem ipsum copy" do
      corpus = described_class.new(seed: 444_555)
      blob = [
        corpus.quest_title, corpus.quest_description, corpus.shout_out_message("Star"),
        corpus.playbook_title(0), corpus.playbook_description,
        described_class::ADVERSARIAL_CASES.values.map(&:values).flatten,
        described_class::LAYOUT_CASES.values
      ].flatten.join(" ").downcase

      expect(blob).not_to include("lorem ipsum")
      expect(blob).not_to include("dolor sit amet")
    end
  end

  describe "cases/happy_path" do
    it "seeds clean approved entities, shout-outs, playbooks, and receipts with zero moderation backlog" do
      load_oaken_scenario "cases/happy_path", seed: 77_001

      expect(Quest.where(moderation_status: "approved").count).to be >= 3
      expect(Quest.where(moderation_status: "pending")).to be_empty
      expect(Spectrum.where(moderation_status: "pending")).to be_empty
      expect(ShoutOut.where(moderation_status: "approved").count).to be >= 3
      expect(PaymentReceipt.count).to be >= 3
      expect(TierLists::List.published.count).to be >= 2
    end
  end

  describe "cases/browse" do
    before do
      division = create(:division)
      4.times do
        team = create(:team, league: division.conference.league)
        create(:membership, team: team, division: division)
        create_list(:player, 3, team: team)
      end
      load_oaken_scenario "cases/browse", seed: 66_004
    end

    it "fills the feed with live posts spread over the past week" do
      expect(ShoutOut.live.count).to eq(48)
      expect(ShoutOut.minimum(:published_at)).to be < 5.days.ago
      expect(ShoutOut.maximum(:published_at)).to be > 1.day.ago
    end

    it "offers approved quests whose achievements can be practiced" do
      expect(Quest.approved).to exist
      expect(Quest.approved.flat_map(&:required_achievements)).to all(have_attributes(practice_scope: be_present))
    end

    it "gives the first fan a week of game history, goal progress, follows and a round to resume" do
      fan = aces.fan_alpha
      expect(fan.game_attempts.pluck(:created_at).map(&:to_date).uniq.size).to be >= 5
      expect(fan.game_rounds.finished).to exist
      expect(fan.game_rounds.unfinished.count).to eq(1)
      expect(fan.goals.where(status: "completed")).to exist
      expect(fan.follows.teams).to exist
    end
  end

  describe "cases/adversarial" do
    it "seeds hostile submissions, reports, escalations, overdue SLA items, and sanctions" do
      load_oaken_scenario "cases/adversarial", seed: 88_002

      expect(Quest.where(moderation_status: "pending").count).to be >= 5
      expect(Quest.where(moderation_status: "pending").where("created_at < ?", 48.hours.ago).count).to be >= 1
      expect(Spectrum.where("name LIKE ?", "%<script>%")).to exist
      expect(ShoutOut.where(moderation_status: "pending").count).to be >= 4
      expect(ShoutOutReport.open.count).to be >= 1
      expect(MixingBoard::Report.open.count).to be >= 2
      expect(MixingBoard::Escalation.open.count).to be >= 2
      expect(PostingWarning.count).to be >= 1
      expect(Mute.active.count).to be >= 1
    end
  end

  describe "cases/layout_stress" do
    it "seeds extreme short/long text, unbroken tokens, scripts, emojis, and 0/1/25 achievement cards" do
      load_oaken_scenario "cases/layout_stress", seed: 99_003

      layout = AthleteAce::Lab::Corpus::LAYOUT_CASES
      empty_quest = Quest.find_by!(name: layout[:single_char_name])
      dense_quest = Quest.find_by!(name: "Dense 25-Achievement Stress Quest (99003)")
      unbroken_quest = Quest.find_by!(name: "#{layout[:unbroken_token_80]}_99003")

      expect(empty_quest.achievements.count).to eq(0)
      expect(dense_quest.achievements.count).to eq(25)
      expect(unbroken_quest.name.length).to be >= 80
      expect(ShoutOut.where(bid_cents: layout[:high_bid_cents])).to exist
      expect(TierLists::List.exists?(name: layout[:single_char_name])).to be(true)
    end
  end

  describe AthleteAce::Lab::Manager do
    subject(:manager) { described_class.new(root: Rails.root, io: StringIO.new) }

    it "refuses dropping protected default, test, or arbitrary database names" do
      expect { manager.validate_lab_db_name!(described_class::DEFAULT_DEV_DB) }
        .to raise_error(AthleteAce::Lab::Manager::SafetyError)
      expect { manager.validate_lab_db_name!(described_class::TEST_DB) }
        .to raise_error(AthleteAce::Lab::Manager::SafetyError)
      expect { manager.validate_lab_db_name!("postgres") }
        .to raise_error(AthleteAce::Lab::Manager::SafetyError)
      expect { manager.validate_lab_db_name!("athlete_ace_lab_happy; DROP TABLE aces") }
        .to raise_error(AthleteAce::Lab::Manager::SafetyError)
      expect(manager.validate_lab_db_name!("athlete_ace_lab_happy_path"))
        .to eq("athlete_ace_lab_happy_path")
    end
  end
end
