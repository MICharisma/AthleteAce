require "rails_helper"

RSpec.describe "Admin overview", type: :request do

  it "requires an admin and shows private zero-state operational metrics" do
    get admin_path
    expect(response).to redirect_to(new_ace_session_path)
    [ create(:ace), create(:ace, role: "moderator") ].each do |viewer|
      sign_in viewer
      get admin_path
      expect(response).to redirect_to(root_path)
      expect(response.body).not_to include("Cash purchases today")
    end
    sign_in create(:ace, :admin)
    get admin_path
    expect(response).to have_http_status(:ok)
    expect(response.headers["Cache-Control"]).to include("private", "no-store")
    document = Nokogiri::HTML(response.body)
    expect(document.at_css('[data-overview="cash"]').text).to eq("$0.00")
    expect(document.at_css('[data-overview="accounts-comparison"]').text).to eq("Yesterday 0 · 7d 3 vs prior 7d 0")
    expect(document.at_css('[data-overview="reviews"]').text).to eq("0")
    expect(document.at_css('[data-overview="overturn-rate"]').text).to eq("Not recorded")
    expect(document.at_css('[data-overview="overdue"]').text).to eq("0")
    expect(document.at_css('[data-overview="backup-status"]').text).to eq("Not configured")
    expect(document.at_css('[data-overview="last-backup"]').text).to eq("None recorded")
    expect(document.css("[data-cash-date]").length).to eq(14)
    expect(response.body).to include("No recorded review events today.", "No open escalations you can view.", "UTC")
    expect(response.body).not_to include("Last seed", "Median decision", "target 60m")
  end

  it "uses UTC boundaries, actual purchase ledger entries and review transitions instead of submissions or trusted creation" do
    today = Time.utc(2026, 10, 24, 12)
    admin = create(:ace, :admin, created_at: today - 2.days)
    author = create(:ace, created_at: today - 2.days)
    reviewer = create(:ace, role: "moderator", display_name: "Rae Carter", created_at: today - 2.days)
    former = create(:ace, role: "moderator", created_at: today - 2.days)
    create(:ace, created_at: today - 8.days)
    travel_to today.beginning_of_day - 1.second do
      buy_credit(author, amount: 100)
      create(:ace)
      quest = create(:quest, created_by: author)
      MixingBoard::Review.call(record: quest, actor: reviewer, action: "approve", revision: 1, status: "pending")
    end
    travel_to today.beginning_of_day do
      buy_credit(author, amount: 200)
    end
    travel_to today + 1.hour do
      buy_credit(author, amount: 1000)
      create(:ace)
    end
    travel_to today do
      buy_credit(author, amount: 300)
      post = submit_credit(ace: author, target: create(:player), bid: 250)
      review_post(post, action: "approve", reviewer: reviewer)
      review_post(post, action: "hide", reviewer: reviewer)
      create(:quest, created_by: author)
      create(:quest, created_by: admin, moderation_status: "approved")
      trusted = create(:quest, name: "Trusted roster guide")
      trusted.moderation_editor = admin
      trusted.update!(name: "Updated trusted roster guide")
      quest = create(:quest, created_by: author)
      MixingBoard::Review.call(record: quest, actor: former, action: "reject", revision: 1, status: "pending", internal_reason: "Needs revision")
      former.destroy!
      create(:ace, :unconfirmed)
      sign_in admin
      Time.use_zone("Pacific/Honolulu") { get admin_path }
      document = Nokogiri::HTML(response.body)
      expect(document.at_css('[data-overview="cash"]').text).to eq("$5.00")
      expect(document.at_css('[data-overview="accounts"]').text).to eq("1")
      expect(document.at_css('[data-overview="accounts-comparison"]').text).to eq("Yesterday 1 · 7d 5 vs prior 7d 1")
      expect(document.at_css('[data-overview="reviews"]').text).to eq("3")
      expect(document.at_css('[data-cash-date="2026-10-23"]').text).to include("$1.00")
      expect(document.at_css('[data-cash-date="2026-10-24"]').text).to include("$5.00", "today")
      expect(document.at_css(".admin-cash").text).to include("$6.00")
      expect(document.at_css(".admin-review-counts").text).to include("Rae Carter", "2 events", "System or deleted account", "1 event")
      expect(document.css("[data-cash-date]").map { |node| node["data-cash-date"] }).to eq((Date.new(2026, 10, 11)..Date.new(2026, 10, 24)).map(&:iso8601))
    end
  end

  it "shows the five oldest visible open escalations, including deleted subjects, and excludes own or resolved cases" do
    admin = create(:ace, :admin)
    author = create(:ace)
    reviewer = create(:ace, role: "moderator")
    escalate = lambda do |subject, actor = reviewer|
      MixingBoard::Escalate.call(subject: subject, actor: actor, reason: "Private handoff context", request_key: SecureRandom.uuid,
        revision: subject.is_a?(Ace) ? nil : subject.moderation_revision, status: subject.is_a?(Ace) ? nil : subject.moderation_status)
    end
    cases = 6.times.map { |index| escalate.call(create(:quest, created_by: author, name: "Visible case #{index}")) }
    cases.first.subject.destroy!
    escalate.call(create(:quest, created_by: admin, moderation_status: "pending", name: "Own private submission"))
    escalate.call(admin)
    resolved = escalate.call(create(:quest, created_by: author, name: "Resolved handoff"))
    MixingBoard::ResolveEscalation.call(escalation: resolved, actor: admin, resolution: "no_change", internal_reason: "Reviewed", lock_version: 0)
    sign_in admin
    expect { get admin_path }.not_to change(MixingBoard::Decision, :count)
    document = Nokogiri::HTML(response.body)
    expect(document.at_css('[data-overview="escalations"]').text).to eq("6")
    expect(document.css(".admin-escalation-list h3").map(&:text)).to eq(5.times.map { |index| "Visible case #{index}" })
    expect(document.css(".admin-escalation-list a").map { |node| node["href"] }).to eq(cases.first(5).map { |record| escalation_path(record) })
    expect(response.body).not_to include("Own private submission", "Resolved handoff", "Private handoff context", "Visible case 5")
  end

  it "surfaces the 30-day cohort overturn rate and pending items past AA-166 internal review targets" do
    now = Time.utc(2026, 10, 25, 12)
    admin = create(:ace, :admin, created_at: now - 10.days)
    author = create(:ace, created_at: now - 10.days)
    reviewer = create(:ace, role: "moderator", created_at: now - 10.days)
    player = create(:player)

    travel_to(now - 5.days) do
      rejected_quest = create(:quest, created_by: author, name: "Needs clarity")
      approved_quest = create(:quest, created_by: author, name: "Clean quest")
      reject_decision = MixingBoard::Review.call(record: rejected_quest, actor: reviewer, action: "reject", revision: 1, status: "pending", internal_reason: "Vague")
      MixingBoard::Review.call(record: approved_quest, actor: reviewer, action: "approve", revision: 1, status: "pending")
      Moderation::Overturn.call(subject: rejected_quest, actor: admin, revision: 1, status: "rejected", target_decision_id: reject_decision.id, outcome: "approve", internal_reason: "Policy exception")
    end

    buy_credit(author)
    travel_to(now - 25.hours) { submit_credit(ace: author, target: player, bid: 125, message: "Overdue paid shout-out") }
    travel_to(now - 2.hours) { submit_credit(ace: author, target: player, bid: 125, message: "Fresh paid shout-out") }
    author.shout_outs.create!(target: player, target_name: player.name, draft_revision: 0, message: "Unfunded shout-out", bid_cents: 100, payment_method: "credit", created_at: now - 72.hours)
    travel_to(now - 49.hours) { create(:quest, created_by: author, name: "Overdue quest") }
    escalated_quest = travel_to(now - 72.hours) { create(:quest, created_by: author, name: "Escalated old quest") }
    MixingBoard::Escalate.call(subject: escalated_quest, actor: reviewer, reason: "Out of queue", request_key: "overview-esc-1", revision: 1, status: "pending")

    travel_to(now) do
      sign_in admin
      get admin_path
      expect(response).to have_http_status(:ok)
      document = Nokogiri::HTML(response.body)
      expect(document.at_css('[data-overview="overturn-rate"]').text).to eq("50.0%")
      expect(document.css(".admin-moderation-health").text).to include("1 of 2 decisions overturned.", "1 overturn recorded in range.", "Internal review benchmarks only")
      expect(document.at_css(".admin-moderation-health a[href*='decision_action=overturn']")).to be_present
      expect(document.at_css('[data-overview="overdue"]').text).to eq("2")
      expect(document.at_css('[data-target-type="ShoutOut"]').text).to include("24h target", "2 waiting · 1 past target")
      expect(document.at_css('[data-target-type="Quest"]').text).to include("48h target", "1 waiting · 1 past target")
    end
  end

  it "surfaces healthy, stale, and failed database backup runs on the overview" do
    admin = create(:ace, :admin)
    sign_in admin
    now = Time.utc(2026, 12, 6, 12, 0, 0)

    BackupRun.create!(
      status: "succeeded",
      trigger: "scheduled",
      database_name: "athlete_ace_staging",
      bucket: "athleteace-backups",
      object_key: "pg/staging/athlete_ace_staging_20261206_041500Z.dump",
      byte_size: 4_194_304,
      retained_count: 5,
      started_at: now - 8.hours,
      finished_at: now - 7.hours
    )

    travel_to(now) do
      get admin_path
      document = Nokogiri::HTML(response.body)
      expect(document.at_css('[data-overview="backup-status"]').text).to eq("Healthy")
      expect(document.at_css('[data-overview="last-backup"]').text).to eq("Dec 6, 2026 · 05:00 UTC")
      expect(document.css(".admin-backup-health").text).to include("4 MB", "5 retained", "Restores are CLI-only")
    end

    travel_to(now + 40.hours) do
      get admin_path
      document = Nokogiri::HTML(response.body)
      expect(document.at_css('[data-overview="backup-status"]').text).to eq("Stale")
    end

    BackupRun.create!(
      status: "failed",
      trigger: "scheduled",
      database_name: "athlete_ace_staging",
      bucket: "athleteace-backups",
      started_at: now + 41.hours,
      finished_at: now + 41.hours + 5.seconds,
      error_message: "S3 timeout"
    )

    travel_to(now + 42.hours) do
      get admin_path
      document = Nokogiri::HTML(response.body)
      expect(document.at_css('[data-overview="backup-status"]').text).to eq("Failed")
      expect(document.css(".admin-backup-health").text).to include("S3 timeout")
    end
  end
end
