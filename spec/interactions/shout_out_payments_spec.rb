require "rails_helper"

RSpec.describe "Shout-out payments and moderation" do
  before do
    @stripe_env = %w[STRIPE_SECRET_KEY STRIPE_WEBHOOK_SECRET].to_h { |key| [ key, ENV[key] ] }
    ENV["STRIPE_SECRET_KEY"] = "sk_test_fixture"
    ENV["STRIPE_WEBHOOK_SECRET"] = "whsec_fixture"
    allow(StripeCheckout).to receive(:call) { |purchase:, return_url:| return_url }
  end

  after do
    @stripe_env.each { |key, value| value ? ENV[key] = value : ENV.delete(key) }
  end

  context "with a credit balance" do
    let(:ace) { create(:ace) }
    let(:reviewer) { create(:ace, role: "moderator") }
    let(:player) { create(:player, first_name: "Jalen", last_name: "Brunson") }
    let(:post) { ace.shout_outs.sole }

    before { buy_credit(ace) }

    def submit_with_credit
      submit_credit(ace: ace, target: player, message: "That fourth quarter was unforgettable!", bid: 250)
    end

    it "saves a draft from a player page and reserves a custom bid from credit" do
      sign_in ace
      visit player_path(player)
      click_link "Write a shout-out draft"
      fill_in "Your message", with: "That fourth quarter was unforgettable!"
      click_button "Save draft"
      expect(page).to have_content("Draft saved. Only you can see it.")
      within('[aria-labelledby="submit-shout-out-title"]') do
        expect(page).to have_content("There isn't enough recent Feed traffic to estimate views yet.")
        fill_in "Your bid (USD)", with: "2.50"
        choose "Use credit"
        click_button "Continue with bid"
      end
      expect(page).to have_css("#shout-out-payment-title", text: "In review")
      expect(page).to have_content("Your bid is reserved.")
      visit wallet_path
      expect(page).to have_css(".wallet-available", text: "$7.50")
      expect(page).to have_css(".wallet-reserved", text: "$2.50")
    end

    it "shows a bid estimate from recent Feed visitor-days" do
      record_feed_traffic(20)
      sign_in ace
      visit edit_shout_out_draft_path(create(:shout_out_draft, author: ace, target: player))
      fill_in "Your bid (USD)", with: "2.50"
      expect(page).to have_css(".payment-reach [role='status']", text: "About 5 Feed views in the first 7 days after approval")

      fill_in "Your bid (USD)", with: "0"
      expect(page).to have_css(".payment-reach [role='status']", text: "Enter an amount to see estimated Feed views.")
    end

    it "updates the extra views estimate for a suggested boost without spending credit" do
      record_feed_traffic(80)
      competitor = create(:ace)
      buy_credit(competitor)
      Pagy::OPTIONS.fetch(:limit).times do
        review_post(submit_credit(ace: competitor, target: player), action: "approve", reviewer: reviewer)
      end
      live_post = submit_with_credit
      review_post(live_post, action: "approve")
      sign_in ace
      visit shout_out_path(live_post)

      within('[aria-labelledby="shout-out-boost-title"]') do
        expect(page).to have_field("Boost amount (USD)", with: "")
        click_button "$2"
        expect(BigDecimal(find_field("Boost amount (USD)").value)).to eq(2)
        expect(page).to have_css('button[aria-pressed="true"]', text: "$2")
        estimate = find(".payment-reach [role='status']", text: /About [1-9]\d* extra Feed views? over the next 7 days/).text
        fill_in "Boost amount (USD)", with: "0.01"
        expect(page).to have_css(".payment-reach [role='status']", text: /About \d+ extra Feed views? over the next 7 days/)
        expect(find(".payment-reach [role='status']").text).not_to eq(estimate)
        expect(page).to have_no_css('button[aria-pressed="true"]')
      end
      expect(live_post.shout_out_boosts).to be_empty
    end

    it "publishes the post to the feed once a reviewer approves it" do
      submit_with_credit
      using_session(:reviewer) do
        sign_in reviewer
        visit moderation_item_path(type: "ShoutOut", id: post.id)
        find("button[data-mixing-board-queue-target='approve']").click
        expect(page).to have_css(".mb-header .mb-eyebrow", text: /approved/i)
      end
      using_session(:visitor) do
        visit feed_path
        expect(page).to have_css(".shout-out-card", text: post.message)
        expect(page).to have_no_content("in review")
      end
    end

    it "returns the full bid to credit when a reviewer hides the post" do
      submit_with_credit
      review_post(post, action: "approve", reviewer: reviewer)
      using_session(:reviewer) do
        sign_in reviewer
        visit moderation_item_path(type: "ShoutOut", id: post.id)
        fill_in "Internal reason or note", with: "Not about the target"
        fill_in "Feedback for the author", with: "Keep your message about this player"
        click_button "Hide"
        expect(page).to have_css(".mb-header .mb-eyebrow", text: /hidden/i)
      end
      sign_in ace # Devise signs in on the next request, so wait until the reviewer is done.
      visit wallet_path
      expect(page).to have_css(".wallet-available", text: "$10.00")
      expect(page).to have_css(".wallet-reserved", text: "$0.00")
      visit shout_out_path(post)
      expect(page).to have_content("full bid has been returned to your credit wallet")
      expect(page).to have_content("Keep your message about this player")
      expect(page).to have_no_content("Not about the target")
    end
  end

  def record_feed_traffic(visitor_count)
    time = 1.day.ago
    visits = Ahoy::Visit.insert_all! Array.new(visitor_count) {
      { visit_token: SecureRandom.uuid, visitor_token: SecureRandom.uuid, started_at: time }
    }, returning: %w[id]
    events = visits.rows.flatten.map { |id| { visit_id: id, name: "page_viewed", time: time, properties: { path: feed_path } } }
    Ahoy::Event.insert_all!(events + events.first(1))
  end

  it "keeps a direct Stripe payment unfunded until confirmed and reserves its whole amount" do
    ace = create(:ace)
    target = create(:team, territory: "New York", mascot: "Knicks")
    draft = ace.shout_out_drafts.create!(target: target, message: "What a comeback!")
    sign_in ace
    visit edit_shout_out_draft_path(draft)
    fill_in "Your bid (USD)", with: "0.50"
    choose "Pay directly with Stripe"
    click_button "Continue with bid"
    expect(page).to have_content("Awaiting payment")
    click_button "Pay with Stripe"
    expect(page).to have_content(/Awaiting payment confirmation/i)
    purchase = ace.stripe_purchases.sole
    expect(CreditEntry.count).to eq(0)
    purchase.fulfill!(paid_session(purchase))
    click_link "Refresh status"
    expect(page).to have_content(/Payment received/i)
    click_link "Credit wallet"
    expect(page).to have_css(".wallet-available", text: "$0.00")
    expect(page).to have_css(".wallet-reserved", text: "$0.50")
  end
end
