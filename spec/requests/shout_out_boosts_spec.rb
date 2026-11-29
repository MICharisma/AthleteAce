require "rails_helper"

RSpec.describe "Boosting a live shout-out", type: :request do
  let(:ace) { create(:ace) }
  let(:target) { create(:player, team: create(:team)) }
  let(:post_record) do
    buy_credit(ace, amount: 1000)
    submit_credit(ace: ace, target: target, message: "A diving catch to end it", bid: 300).tap { |post| review_post(post, action: "approve") }
  end

  def reach(name) = response.parsed_body.at_css("[data-reach='#{name}']").text

  it "spends credit once per request, shows the boost on the post, and returns it when the post is taken down" do
    sign_in ace
    2.times { post shout_out_shout_out_boosts_path(post_record), params: { amount: "2.50", request_key: "boost-once" } }
    expect(response).to redirect_to(shout_out_path(post_record))
    expect(post_record.shout_out_boosts.sole).to have_attributes(amount_cents: 250, status: "spent")
    expect(CreditAccount.for(ace).available_cents).to eq(1000 - 300 - 250)

    follow_redirect!
    expect(response.body).to include("Boosted by $2.50. The new weight starts now.")
    expect(reach("bid")).to eq("$3.00")
    expect(reach("boosted")).to eq("$2.50")
    expect(response.parsed_body.at_css(".shout-out-boost-history li").text).to include("$2.50", "0 views since")

    post shout_out_shout_out_boosts_path(post_record), params: { amount: "50.00", request_key: "too-much" }
    follow_redirect!
    expect(response.body).to include("There is not enough available credit")
    expect(post_record.shout_out_boosts.count).to eq(1)

    review_post(post_record.reload, action: "hide")
    expect(post_record.shout_out_boosts.sole.status).to eq("refunded")
    expect(CreditAccount.for(ace).available_cents).to eq(1000)
    get shout_out_path(post_record)
    expect(response.parsed_body.at_css(".shout-out-boost-history li").text).to include("Returned to your credit wallet")
    expect(response.parsed_body.at_css("#shout-out-boost-title")).to be_nil
  end

  it "boosts only the ace's own live posts" do
    buy_credit(ace)
    pending = submit_credit(ace: ace, target: target, message: "Still in review")
    sign_in ace
    post shout_out_shout_out_boosts_path(pending), params: { amount: "1.00", request_key: SecureRandom.uuid }
    follow_redirect!
    expect(response.body).to include("Only your own live shout-outs can be boosted.")
    expect(response.parsed_body.at_css("#shout-out-boost-title")).to be_nil

    stranger = create(:ace)
    buy_credit(stranger)
    foreign = submit_credit(ace: stranger, target: target).tap { |post| review_post(post, action: "approve") }
    post shout_out_shout_out_boosts_path(foreign), params: { amount: "1.00", request_key: SecureRandom.uuid }
    expect(response).to have_http_status(:not_found)
    expect(ShoutOutBoost.count).to eq(0)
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
    sign_in create(:ace, moderator: true)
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
      ShoutOutBoost.purchase!(post: post_record, ace: ace, amount_cents: 100, request_key: "after-one-view")
    end
    travel 2.hours do
      %w[a b].each { reset!; get feed_post_path(post_record) }
      sign_in ace
      get shout_out_path(post_record)
    end
    expect(reach("views")).to eq("3")
    expect(response.parsed_body.at_css(".shout-out-boost-history li").text).to include("$1.00", "2 views since")
  end
end
