require "rails_helper"

# Fits the pages that show user-written text against the lab's layout_stress
# scenario: one-character and maximum-length names, 80-character unbroken
# tokens, diacritics, non-Latin and right-to-left scripts, emoji-dense
# shout-outs, a top bid, and quests with 0, 1 and 25 achievements.
RSpec.describe "Lab layout_stress layout", :oaken, type: :system do
  let(:layout) { AthleteAce::Lab::Corpus::LAYOUT_CASES }

  before do
    load_oaken_scenario "cases/layout_stress", seed: 99_003
    sign_in aces.max_author
    phone_viewport
  end

  it "fits quests, achievements and spectrums written at the extremes on a phone" do
    quests = Quest.where(created_by: [ aces.short_author, aces.max_author, aces.fan_alpha, aces.fan_beta, aces.fan_gamma ])
    spectrums = Spectrum.where(created_by: aces.max_author)
    expect(quests.count).to eq(6)
    expect_pages_to_fit quests_path, *quests.map { quest_path it }, spectrums_path, *spectrums.map { spectrum_path it }
  end

  it "fits emoji-dense, unbroken and non-Latin shout-outs on a phone" do
    shout_outs = ShoutOut.where(created_by: aces.max_author)
    expect(shout_outs.count).to eq(3)
    expect_pages_to_fit feed_path, shout_outs_path, *shout_outs.map { feed_post_path it }
  end

  it "fits one-character and maximum-length playbooks on a phone" do
    playbooks = TierLists::List.where(owner: aces.max_author)
    expect(playbooks.count).to eq(2)
    expect_pages_to_fit tier_lists.lists_path, *playbooks.map { tier_lists.list_path it }
  end
end
