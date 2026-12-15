require "rails_helper"

RSpec.describe "Quest approval attribution", type: :request do
  let(:author) { create :ace }
  let(:reviewer) { create :ace, role: "moderator" }

  def days_alive
    Nokogiri::HTML(response.body).at_css(".quest-activity div:first-child dd").text
  end

  it "counts a quest's days alive from its approval rather than its creation" do
    quest = nil
    travel_to(Time.utc(2026, 10, 20, 12)) { quest = create :quest, created_by: author }
    travel_to(Time.utc(2026, 10, 22, 12)) do
      MixingBoard::Review.call(record: quest, actor: reviewer, action: "approve", revision: quest.moderation_revision, status: quest.moderation_status)
    end
    travel_to(Time.utc(2026, 10, 27, 12)) { get quest_path(quest) }
    expect(days_alive).to eq("5")
  end

  it "counts from creation when an approved quest has no recorded approval" do
    quest = nil
    travel_to(Time.utc(2026, 10, 20, 12)) { quest = create :quest }
    MixingBoard::Decision.where(subject: quest).delete_all
    travel_to(Time.utc(2026, 10, 27, 12)) { get quest_path(quest) }
    expect(days_alive).to eq("7")
  end
end
