output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Your shout-out"
  concat(browse_header "Your shout-out", eyebrow: "Feed" do
    concat link_to "My shout-outs", shout_outs_path, class: "tool-button"
    concat link_to "Credit wallet", wallet_path, class: "tool-button"
  end)
  awaiting_payment = @shout_out.funding_status == "unfunded"
  if awaiting_payment || @shout_out.funding_status == "reserved"
    html.section(class: "payment-panel shout-out-payment", data: { funding: @shout_out.funding_status }, aria: { labelledby: "shout-out-payment-title" }) do
      html.div(class: "shout-out-payment-post") do
        html.h2(class: "payment-heading") { @shout_out.target_name }
        html.p(class: "draft-message") { @shout_out.message }
      end
      html.div(class: "shout-out-payment-summary") do
        html.h2(id: "shout-out-payment-title", class: "payment-heading") { t(awaiting_payment ? ".pending_shout_out" : ".in_review") }
        html.p(class: "payment-amount") { number_to_currency(@shout_out.bid_cents / 100.to_d) }
        if awaiting_payment
          html.p { "This shout-out is not in the review queue yet." }
          html.p(class: "payment-note") { "Stripe charges your card now. Your full payment is reserved as credit during review. Rejection or removal returns the amount to your credit wallet." }
          concat button_to "Pay with Stripe", pay_shout_out_path(@shout_out), class: "game-button", disabled: !StripeCheckout.configured?, data: { turbo: false }
          html.p(class: "payment-note") { "Stripe payments are not configured yet." } unless StripeCheckout.configured?
        else
          html.p { t(".reserved_explanation") }
        end
      end
    end
  else
    html.section(class: "round-panel shout-out-card") do
      html.h2(class: "profile-section-title") { @shout_out.target_name }
      html.p(class: "draft-message") { @shout_out.message }
      html.p do
        html.plain "Bid: "
        concat number_to_currency @shout_out.bid_cents / 100.to_d
      end
      if @shout_out.funding_status == "refunded"
        html.p do
          concat @shout_out.moderation_status.humanize
          html.plain ". The full bid has been returned to your credit wallet."
        end
        decision = @shout_out.moderation_decisions.where(to_status: %w[rejected hidden]).order(created_at: :desc, id: :desc).first
        if decision&.author_feedback.present?
          html.p { decision.author_feedback }
        end
        audit_overturn = @shout_out.moderation_decisions.where(action: "overturn", revision: @shout_out.moderation_revision).where("from_status = to_status").order(created_at: :desc, id: :desc).first
        if audit_overturn.present?
          html.p(class: "round-caption") { "An admin overturned the earlier moderation decision. Because your bid was already refunded, use Copy to new draft below to submit a newly funded version." }
        end
      else
        html.p { "Live. Your bid has been spent." }
        concat link_to "View Feed", feed_path, class: "tool-button"
      end
    end
  end
  if @shout_out.live? || @shout_out.views_count.positive?
    html.section(class: "round-panel", aria: { labelledby: "shout-out-reach-title" }) do
      html.h2(id: "shout-out-reach-title", class: "profile-section-title") { t(".reach") }
      html.dl(class: "shout-out-bid-totals shout-out-reach") do
        html.div do
          html.dt { t(".views") }
          html.dd(data: { reach: "views" }) { number_with_delimiter(@shout_out.views_count) }
        end
        html.div do
          html.dt { t(".bid") }
          html.dd(data: { reach: "bid" }) { number_to_currency(@shout_out.bid_cents / 100.to_d) }
        end
        html.div do
          html.dt { t(".boosted") }
          html.dd(data: { reach: "boosted" }) { number_to_currency(@shout_out.boosted_cents / 100.to_d) }
        end
      end
      html.p(class: "round-caption") { t(".views_rule") }
    end
  end
  concat render "shout_out_boosts/panel", post: @shout_out, available_cents: @available_cents
  concat render "shout_out_boosts/history", boosts: @boosts, owner: true
  if @shout_out.targets_available? && !current_ace.active_posting_mute
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") { "Start another submission" }
      html.p { "Copy this message and its recipients into a private draft. Choose and fund a new bid when you submit it." }
      concat button_to "Copy to new draft", copy_to_draft_shout_out_path(@shout_out), class: "tool-button"
    end
  end
end
