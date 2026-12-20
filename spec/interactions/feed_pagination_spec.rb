require "rails_helper"

RSpec.describe "Feed pagination" do
  let(:author) { create(:ace) }
  let(:team) { create(:team) }

  before do
    buy_credit(author)
    11.times do |index|
      post = submit_credit(ace: author, target: team, message: "Cubs hustle #{index}", bid: 1)
      review_post(post, action: "approve")
    end
  end

  def post_order = all('article[id^="shout_out_"]').map { |node| node[:id] }

  # jsdom's IntersectionObserver never fires, so a lazy frame's src never loads on
  # its own. Flipping the next stub to eager loading starts the same fetch the
  # reader's scroll would have.
  def reach_end_of_loaded_posts
    find("turbo-frame.feed-next-page-frame[loading='lazy']", visible: :all)
      .execute_script("this.setAttribute('loading', 'eager')")
  end

  it "starts a new list when changing filters after loading a second page" do
    visit feed_path
    reach_end_of_loaded_posts
    expect(post_order.size).to eq(10)
    fill_in "q", with: "hustle"
    click_button "Search posts"
    expect(post_order.size).to eq(5)
    reach_end_of_loaded_posts
    expect(post_order.uniq.size).to eq(10)
    expect(page).to have_field("q", with: "hustle")
  end

  it "loads consecutive pages without changing the feed location or duplicating posts" do
    visit feed_path(q: "hustle")
    expect(page).to have_css('article[id^="shout_out_"]', count: 5)
    first_order = post_order
    expect(page).to have_css("turbo-frame[id^='shout-out-posts-page-2-'][loading='lazy']", visible: :all)

    reach_end_of_loaded_posts
    expect(page).to have_css('article[id^="shout_out_"]', count: 10)
    expect(post_order.first(5)).to eq(first_order)

    reach_end_of_loaded_posts
    expect(page).to have_css('article[id^="shout_out_"]', count: 11)
    expect(post_order.uniq.size).to eq(post_order.size)
    expect(page).to have_current_path(feed_path(q: "hustle"))
    expect(page).not_to have_css("nav.pagy")
  end

  it "keeps posts from an already-loaded page through a refresh" do
    visit feed_path(q: "hustle")
    expect(page).to have_css('article[id^="shout_out_"]', count: 5)
    reach_end_of_loaded_posts
    expect(page).to have_css('article[id^="shout_out_"]', count: 10)
    loaded_page_two = post_order.last(5)

    execute_script('document.addEventListener("turbo:morph", () => document.documentElement.dataset.refreshed = "yes")')
    post = submit_credit(ace: author, target: team, message: "Cubs hustle in the clutch", bid: 1)
    review_post(post, action: "approve")

    expect(page).to have_css('html[data-refreshed="yes"]')
    expect(page).to have_css('article[id^="shout_out_"]', count: 10)
    expect(post_order & loaded_page_two).to eq(loaded_page_two)
    expect(post_order.uniq.size).to eq(post_order.size)
    expect(page).to have_current_path(feed_path(q: "hustle"))
  end

  it "removes a hidden post from an already-loaded page" do
    visit feed_path(q: "hustle")
    expect(page).to have_css('article[id^="shout_out_"]', count: 5)
    reach_end_of_loaded_posts
    expect(page).to have_css('article[id^="shout_out_"]', count: 10)
    hidden_id = post_order[7]
    survivors = post_order - [ hidden_id ]

    review_post(ShoutOut.find(hidden_id.delete_prefix("shout_out_")), action: "hide")

    expect(page).to have_no_css("##{hidden_id}")
    expect(post_order).to eq(survivors)
  end
end
