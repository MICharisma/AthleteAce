# frozen_string_literal: true

class Feed::Submission < Feed::Page
  register_value_helper :current_ace
  register_value_helper :number_with_delimiter

  def initialize(post)
    @post = post
  end

  def payment
    awaiting_payment = @post.funding_status == "unfunded"
    section(class: "payment-panel shout-out-payment", data: { funding: @post.funding_status }, aria: { labelledby: "shout-out-payment-title" }) do
      div(class: "shout-out-payment-post") { message "payment-heading" }
      div(class: "shout-out-payment-summary") do
        h2(id: "shout-out-payment-title", class: "payment-heading") do
          t(awaiting_payment ? "shout_outs.show.pending_shout_out" : "shout_outs.show.in_review")
        end
        p(class: "payment-amount") { usd @post.bid_cents }
        if awaiting_payment
          pay_with_stripe
        else
          p { t("shout_outs.show.reserved_explanation") }
        end
      end
    end
  end

  def outcome(feedback:, overturned:)
    section(class: "round-panel shout-out-card") do
      message "profile-section-title"
      p { "Bid: #{usd @post.bid_cents}" }
      if @post.funding_status == "refunded"
        refund feedback, overturned
      else
        p { "Live. Your bid has been spent." }
        link_to "View Feed", feed_path, class: "tool-button"
      end
    end
  end

  def reach
    return unless @post.live? || @post.views_count.positive?

    render RoundPanel.new(t("shout_outs.show.reach"), id: "shout-out-reach-title") do
      render Payments::Breakdown.new("shout-out-bid-totals shout-out-reach") do |lines|
        lines.line t("shout_outs.show.views"), number_with_delimiter(@post.views_count), data: { reach: "views" }
        lines.line t("shout_outs.show.bid"), usd(@post.bid_cents), data: { reach: "bid" }
        lines.line t("shout_outs.show.boosted"), usd(@post.boosted_cents), data: { reach: "boosted" }
      end
      p(class: "round-caption") { t("shout_outs.show.views_rule") }
    end
  end

  def copy_to_draft
    return unless @post.targets_available? && !current_ace.active_posting_mute

    render RoundPanel.new("Start another submission") do
      p { "Copy this message and its recipients into a private draft. Choose and fund a new bid when you submit it." }
      button_to "Copy to new draft", copy_to_draft_shout_out_path(@post), class: "tool-button"
    end
  end

  private

  def message(classes)
    h2(class: classes) { @post.target_name }
    p(class: "draft-message") { @post.message }
  end

  def refund(feedback, overturned)
    p { "#{@post.moderation_status.humanize}. The full bid has been returned to your credit wallet." }
    p { feedback } if feedback.present?
    if overturned
      p(class: "round-caption") { "An admin overturned the earlier moderation decision. Because your bid was already refunded, use Copy to new draft below to submit a newly funded version." }
    end
  end

  def pay_with_stripe
    p { "This shout-out is not in the review queue yet." }
    p(class: "payment-note") { "Stripe charges your card now. Your full payment is reserved as credit during review. Rejection or removal returns the amount to your credit wallet." }
    button_to "Pay with Stripe", pay_shout_out_path(@post), class: "game-button", disabled: !StripeCheckout.configured?, data: { turbo: false }
    p(class: "payment-note") { "Stripe payments are not configured yet." } unless StripeCheckout.configured?
  end
end
