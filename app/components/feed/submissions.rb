# frozen_string_literal: true

class Feed::Submissions < Feed::Page
  register_output_helper :shout_out_history_summary

  BID_LABELS = {
    "unfunded" => "Awaiting payment",
    "reserved" => "Reserved for review",
    "spent" => "Spent on live posts",
    "refunded" => "Returned as credit"
  }.freeze

  def initialize(counts)
    @counts = counts
  end

  def totals(bids, boosts)
    render RoundPanel.new("Your bid totals", id: "bid-totals-title") do
      p(class: "round-caption") { "Across all your submissions. Your available credit is in the wallet." }
      render Payments::Breakdown.new do |lines|
        BID_LABELS.each do |status, label|
          lines.line label, usd(bids.fetch(status, 0)), data: { bid_total: status }
        end
        lines.line "Spent on boosts", usd(boosts), data: { bid_total: "boosts" }
      end
    end
  end

  def filters(choices, selected)
    nav(class: "page-actions shout-out-history-filters", "aria-label": "Filter your shout-outs") do
      choices.each do |status, filter|
        link_to "#{filter.fetch(:label)} (#{@counts.fetch(status)})", shout_outs_path(status: status), class: "tool-button", aria: { current: (selected == status ? "page" : nil) }
      end
    end
  end

  def submissions(posts, pagy)
    return empty_history if posts.empty?

    posts.each do |post|
      article(class: "round-panel") do
        h2(class: "profile-section-title") { post.target_name }
        p(class: "draft-message") { post.message }
        p { shout_out_history_summary post }
        link_to "Details", shout_out_path(post), class: "tool-button"
      end
    end
    pagination pagy
  end

  private

  def empty_history
    section(class: "round-panel") do
      if @counts.fetch("all").zero?
        h2 { "No shout-outs yet." }
        p { "Write a draft and choose your bid to submit one." }
      else
        h2 { "No shout-outs in this status." }
        link_to "Show all shout-outs", shout_outs_path, class: "tool-button"
      end
    end
  end
end
