require "rails_helper"

RSpec.describe "Boosting a live shout-out", type: :request do
  let(:ace) { create(:ace) }
  let(:fan) { create(:ace, display_name: "Dana Fan") }
  let(:target) { create(:player, team: create(:team)) }
  let(:post_record) do
    buy_credit(ace, amount: 1000)
    submit_credit(ace: ace, target: target, message: "A diving catch to end it", bid: 300).tap { |post| review_post(post, action: "approve") }
  end

  def reach(name) = response.parsed_body.at_css("[data-reach='#{name}']").text
  def history = response.parsed_body.css(".shout-out-boost-history li")
  def wallet(owner) = CreditAccount.for(owner).available_cents

  it "spends credit once per request, shows the boost on the post, and returns it when the post is taken down" do
    sign_in ace
    2.times { post shout_out_shout_out_boosts_path(post_record), params: { amount: "2.50", request_key: "boost-once" } }
    expect(response).to redirect_to(shout_out_path(post_record))
    expect(post_record.shout_out_boosts.sole).to have_attributes(amount_cents: 250, status: "spent")
    expect(wallet(ace)).to eq(1000 - 300 - 250)

    follow_redirect!
    expect(response.body).to include("Boosted by $2.50. The new weight starts now.")
    expect(reach("bid")).to eq("$3.00")
    expect(reach("boosted")).to eq("$2.50")
    expect(history.sole.text).to include("$2.50", "You", "0 views since")

    post shout_out_shout_out_boosts_path(post_record), params: { amount: "50.00", request_key: "too-much" }
    follow_redirect!
    expect(response.body).to include("There is not enough available credit")
    expect(post_record.shout_out_boosts.count).to eq(1)

    review_post(post_record.reload, action: "hide")
    expect(post_record.shout_out_boosts.sole).to have_attributes(status: "refunded", returned_cents: 250)
    expect(wallet(ace)).to eq(1000)
    get shout_out_path(post_record)
    expect(history.sole.text).to include("Returned in full because the post was taken down.")
    expect(response.parsed_body.at_css("#shout-out-boost-title")).to be_nil
  end

  it "lets another ace boost a live post from its permalink, privately to the creator and the booster" do
    buy_credit(fan, amount: 800)
    sign_in fan
    get feed_post_path(post_record)
    expect(response.parsed_body.at_css("#boost form")).to be_present
    expect(response.parsed_body.at_css("#boost").text).to include("The person who wrote the shout-out can cancel your boost", "$8.00")
    expect(response.parsed_body.at_css("article .shout-out-more-menu a[href$='#boost']").text).to eq("Boost")

    post shout_out_shout_out_boosts_path(post_record), params: { amount: "4.00", request_key: "from-a-fan" }
    expect(response).to redirect_to(feed_post_path(post_record, anchor: "boost"))
    expect(post_record.shout_out_boosts.sole).to have_attributes(booster: fan, amount_cents: 400, status: "spent")
    expect(wallet(fan)).to eq(400)
    expect(wallet(ace)).to eq(1000 - 300)

    follow_redirect!
    expect(response.body).to include("Boosted by $4.00. The new weight starts now.")
    expect(response.parsed_body.at_css("#shout-out-boosts-title").text).to eq("Your boosts")
    expect(history.sole.text).to include("$4.00", "0 views since")
    expect(history.css("button")).to be_empty

    bystander = create(:ace)
    sign_in bystander
    get feed_post_path(post_record)
    expect(response.parsed_body.at_css("#shout-out-boosts-title")).to be_nil

    sign_in ace
    get shout_out_path(post_record)
    expect(reach("boosted")).to eq("$4.00")
    expect(history.sole.text).to include("Dana Fan", "$4.00")
    expect(history.sole.at_css("button").text).to include("Cancel and return $4.00")
    expect(history.sole.at_css("form")["data-turbo-confirm"]).to include("all of it goes back to Dana Fan's credit wallet")
  end

  it "asks a signed-out visitor to sign in before boosting" do
    post_record
    get feed_post_path(post_record)
    expect(response.parsed_body.at_css("#boost a[href='#{new_ace_session_path}']").text).to eq("Sign in to boost")
    expect(response.parsed_body.at_css("#boost form")).to be_nil
    post shout_out_shout_out_boosts_path(post_record), params: { amount: "1.00", request_key: SecureRandom.uuid }
    expect(response).to redirect_to(new_ace_session_path)
  end

  it "boosts only live posts, and a pending post stays invisible to everyone but its creator" do
    buy_credit(ace)
    pending = submit_credit(ace: ace, target: target, message: "Still in review")
    sign_in ace
    post shout_out_shout_out_boosts_path(pending), params: { amount: "1.00", request_key: SecureRandom.uuid }
    follow_redirect!
    expect(response.body).to include("Only live shout-outs can be boosted.")
    expect(response.parsed_body.at_css("#shout-out-boost-title")).to be_nil

    buy_credit(fan)
    sign_in fan
    post shout_out_shout_out_boosts_path(pending), params: { amount: "1.00", request_key: SecureRandom.uuid }
    expect(response).to have_http_status(:not_found)
    expect(ShoutOutBoost.count).to eq(0)
    expect(wallet(fan)).to eq(1000)
  end

  it "returns the unused part of a boost to the ace who bought it when the post's creator cancels" do
    buy_credit(fan, amount: 1000)
    bought_at = Time.current.change(usec: 0)
    boost = travel_to(bought_at) { ShoutOutBoost.purchase!(post: post_record, booster: fan, amount_cents: 400, request_key: "to-cancel") }
    get feed_post_path(post_record)
    travel_to(bought_at + 1.day) { get feed_post_path(post_record) }
    expect(post_record.reload.views_count).to eq(2)

    travel_to(bought_at + 2.days) do
      expect(boost.remaining_cents).to eq(200)
      sign_in ace
      get shout_out_path(post_record)
      expect(history.sole.at_css("button").text).to include("Cancel and return $2.00")
      expect(history.sole.at_css("form")["data-turbo-confirm"]).to include("Cancel this $4.00 boost?", "$2.00 goes back to Dana Fan's credit wallet")

      2.times { delete shout_out_shout_out_boost_path(post_record, boost) }
      expect(response).to redirect_to(shout_out_path(post_record))
      follow_redirect!
      expect(response.parsed_body.text).to include("Boost cancelled. $2.00 went back to Dana Fan's credit wallet.")
    end

    expect(boost.reload).to have_attributes(status: "cancelled", returned_cents: 200, cancelled_at: bought_at + 2.days)
    expect(wallet(fan)).to eq(1000 - 400 + 200)
    expect(wallet(ace)).to eq(1000 - 300)
    expect(post_record.boosted_cents).to eq(0)
    expect(CreditEntry.where(source: boost).pluck(:kind, :available_delta)).to match_array([ [ "boost", -400 ], [ "boost_cancelled", 200 ] ])
    reset!
    travel_to(bought_at + 3.days) { get feed_post_path(post_record) }
    sign_in ace
    get shout_out_path(post_record)
    expect(reach("views")).to eq("3")
    expect(history.sole.text).to include("Cancelled. $2.00 went back to the wallet. 2 views while active.")
    expect(history.sole.at_css("button")).to be_nil
    expect(reach("boosted")).to eq("$0.00")

    review_post(post_record.reload, action: "hide")
    expect(boost.reload.status).to eq("cancelled")
    expect(wallet(fan)).to eq(1000 - 400 + 200)

    sign_in fan
    get wallet_path
    expect(response.body).to include("Boost cancelled")
    get shout_outs_path
    expect(response.parsed_body.at_css("[data-bid-total='boosts']").text).to eq("$2.00")
  end

  it "lets only the post's creator cancel a boost" do
    buy_credit(fan)
    boost = ShoutOutBoost.purchase!(post: post_record, booster: fan, amount_cents: 400, request_key: "protected")
    [ fan, create(:ace) ].each do |outsider|
      sign_in outsider
      delete shout_out_shout_out_boost_path(post_record, boost)
      expect(response).to have_http_status(:not_found)
    end
    sign_out fan
    delete shout_out_shout_out_boost_path(post_record, boost)
    expect(response).to redirect_to(new_ace_session_path)
    expect(boost.reload.status).to eq("spent")
    expect(wallet(fan)).to eq(600)
  end

  it "refunds every ace's boosts in full when a moderator takes the post down" do
    buy_credit(fan, amount: 800)
    ShoutOutBoost.purchase!(post: post_record, booster: fan, amount_cents: 500, request_key: "fan")
    ShoutOutBoost.purchase!(post: post_record, booster: ace, amount_cents: 200, request_key: "author")
    review_post(post_record.reload, action: "hide")
    expect(wallet(fan)).to eq(800)
    expect(wallet(ace)).to eq(1000)
    expect(post_record.shout_out_boosts.pluck(:status)).to all(eq("refunded"))
  end

  it "counts a view once per visitor per day, leaving out the author, prefetches and staff" do
    post_record
    get feed_path, headers: { "X-Sec-Purpose" => "prefetch" }
    expect(post_record.reload.views_count).to eq(0)
    get feed_path
    get feed_path
    get feed_post_path(post_record)
    expect(post_record.reload.views_count).to eq(1)

    reset!
    get feed_path
    reset!
    sign_in create(:ace, role: "moderator")
    get feed_path
    expect(post_record.reload.views_count).to eq(2)

    reset!
    sign_in ace
    get feed_path
    travel 1.day do
      reset!
      get team_path(target.team, tab: "wall")
      get feed_path
    end
    expect(post_record.reload.views_count).to eq(3)

    sign_in ace
    get shout_out_path(post_record)
    expect(reach("views")).to eq("3")
    get shout_outs_path(status: "live")
    expect(response.parsed_body.at_css("article [data-views]").text).to eq("3 views")
  end

  it "shows how many views arrived after each boost" do
    post_record
    get feed_path
    travel 1.hour do
      ShoutOutBoost.purchase!(post: post_record, booster: ace, amount_cents: 100, request_key: "after-one-view")
    end
    travel 2.hours do
      %w[a b].each { reset!; get feed_post_path(post_record) }
      sign_in ace
      get shout_out_path(post_record)
    end
    expect(reach("views")).to eq("3")
    expect(history.sole.text).to include("$1.00", "2 views since")
  end
end
