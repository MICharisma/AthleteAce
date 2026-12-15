require "rails_helper"

RSpec.describe "Admin moderation oversight workflow" do

  let(:admin) { create :ace, :admin, username: "morgan_lee", display_name: "Morgan Lee" }

  before do
    now = Time.current.utc
    reviewer = create :ace, role: "moderator", username: "roster_rae", display_name: "Rae Carter"
    author = create :ace, username: "june_morris", display_name: "June Morris"
    quest = spectrum = nil
    travel_to(now - 2.days) do
      quest = create :quest, name: "Learn the Northern backcourt", created_by: author
      spectrum = create :spectrum, name: "Composure", created_by: author
    end
    travel_to(now - 2.days + 1.hour) { MixingBoard::Review.call(record: quest, actor: reviewer, action: "approve", revision: 1, status: "pending") }
    travel_to(now - 2.days + 3.hours) { MixingBoard::Review.call(record: spectrum, actor: reviewer, action: "reject", revision: 1, status: "pending", internal_reason: "Clarify the scale endpoints.") }
    travel_to(now - 1.day) { MixingBoard::Review.call(record: quest, actor: reviewer, action: "hide", revision: 1, status: "approved", internal_reason: "The roster needs another check.") }
    travel_to(now - 1.day + 1.hour) { MixingBoard::Review.call(record: quest, actor: reviewer, action: "reopen", revision: 1, status: "hidden") }
    travel_to(now - 1.day + 2.hours) { MixingBoard::Review.call(record: quest, actor: reviewer, action: "approve", revision: 1, status: "pending") }
    create :quest, name: "Reference roster collection"
    sign_in admin
  end

  it "summarizes recorded decisions and reversals from the admin overview" do
    visit admin_path
    click_link "Moderation oversight"
    expect(page).to have_current_path(admin_moderation_oversight_path)
    expect(page).to have_css('[data-oversight="total"]', text: "5")
    expect(page).to have_css('[data-oversight="changes"]', text: "2")
    expect(page).to have_css('[data-oversight="overturn-rate"]', text: "0.0%")
    expect(page).to have_content("3 of 3 decision pairs matched.")
    expect(page).to have_content("0 of 4 decisions overturned.")
  end

  it "narrows the metrics to one content type" do
    visit admin_moderation_oversight_path
    select "Quests", from: "Content type"
    click_button "Apply filters"
    expect(page).to have_css('[data-oversight="total"]', text: "4")
  end

  it "opens a metric's matching decisions in the moderation log with exportable filters" do
    visit admin_moderation_oversight_path
    select "Quests", from: "Content type"
    click_button "Apply filters"
    find('a[aria-label="Quests approve: 2 events"]').click
    expect(page).to have_css('body[data-side="mod"]')
    expect(page).to have_checked_field("Review transitions only")
    expect(page).to have_select("Content type", selected: "Quest")
    expect(page).to have_select("Action", selected: "Approve")
    expect(page).to have_css(".moderation-list .moderation-row", count: 2)
    expect(page).to have_no_content("Reference roster collection")
    query = Rack::Utils.parse_nested_query(URI.parse(find_link("Export CSV")[:href]).query)
    expect(query).to include("reviews_only" => "1", "item_type" => "Quest", "decision_action" => "approve")
  end

  it "surfaces formal overturn rates and drills down to overturned decisions" do
    spectrum = Spectrum.find_by!(name: "Composure")
    reject_decision = spectrum.moderation_decisions.where(action: "reject").sole
    Moderation::Overturn.call(
      subject: spectrum,
      actor: admin,
      revision: spectrum.moderation_revision,
      status: spectrum.moderation_status,
      target_decision_id: reject_decision.id,
      outcome: "approve",
      internal_reason: "Scale endpoints were verified."
    )

    visit admin_moderation_oversight_path
    select "Spectrums", from: "Content type"
    click_button "Apply filters"

    expect(page).to have_css('[data-oversight="overturn-rate"]', text: "100.0%")
    expect(page).to have_content("1 of 1 decisions overturned.")
    expect(page).to have_content("1 overturn recorded in range.")

    find('a[aria-label="Spectrums overturn: 1 events"]').click
    expect(page).to have_checked_field("Review transitions only")
    expect(page).to have_select("Content type", selected: "Spectrum")
    expect(page).to have_select("Action", selected: "Overturn")
    expect(page).to have_content("Overturns reject decision")
    expect(page).to have_content("Scale endpoints were verified.")
    query = Rack::Utils.parse_nested_query(URI.parse(find_link("Export CSV")[:href]).query)
    expect(query).to include("reviews_only" => "1", "item_type" => "Spectrum", "decision_action" => "overturn")
  end
end
