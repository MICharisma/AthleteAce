require "rails_helper"

RSpec.describe "Content reports" do
  it "keeps a reported Playbook live and hides a reported quest from their own queue rows" do
    author = create(:ace)
    reporter = create(:ace)
    reviewer = create(:ace, role: "moderator")
    quest = create(:quest, name: "Park histories", created_by: author)
    MixingBoard::Review.call(record: quest, actor: reviewer, action: "approve", revision: quest.moderation_revision, status: "pending")
    list = TierLists::List.create!(name: "Top defenders", owner: author, privacy: :published)
    quest_report = MixingBoard::Report.create!(subject: quest, reporter: reporter, reason: "Spam")
    list_report = MixingBoard::Report.create!(subject: list, reporter: reporter, reason: "Spam")

    sign_in reviewer
    visit moderate_content_reports_path
    execute_script "document.querySelector('.navigation-container').dataset.mounted = 'yes'"
    within(find("article", text: list.name)) { click_button "Keep live" }
    expect(page).to have_css(".navigation-container[data-mounted=yes]")
    expect(page).to have_content("1 reported item")
    expect(page).to have_css('[role="status"]', text: "Reports resolved")
    expect(list_report.reload.resolution).to eq("kept_live")
    expect(quest_report.reload.resolution).to be_nil

    within(find("article", text: quest.name)) { click_button "Hide" }
    expect(quest_report.reload.resolution).to eq("hidden")
    expect(quest.reload.moderation_status).to eq("hidden")
    expect(page).to have_content("No open content reports.")
    expect(page).to have_content("0 reported items")
    expect(page).to have_css(".navigation-container[data-mounted=yes]")
  end

  it "refreshes a stale row with the new report instead of applying an old decision" do
    list = TierLists::List.create!(name: "Top defenders", owner: create(:ace), privacy: :published)
    MixingBoard::Report.create!(subject: list, reporter: create(:ace), reason: "Spam")
    sign_in create(:ace, role: "moderator")
    visit moderate_content_reports_path
    MixingBoard::Report.create!(subject: list, reporter: create(:ace), reason: "Spam")

    click_button "Keep live"
    expect(page).to have_css("#content-reports [role=alert]", text: "Reports changed.")
    expect(page).to have_content("2 open reports")
    expect(MixingBoard::Report.open.where(subject: list).count).to eq(2)
  end
end
