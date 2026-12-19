content_for :title, "Your shout-out"

output_buffer << Feed::Submission.new(@shout_out).render_in(self) do |page|
  page.heading "Your shout-out" do
    page.link_to "My shout-outs", shout_outs_path, class: "tool-button"
    page.link_to "Credit wallet", wallet_path, class: "tool-button"
  end
  if @shout_out.funding_status.in?(%w[unfunded reserved])
    page.payment
  else
    page.outcome feedback: @author_feedback, overturned: @audit_overturn
  end
  page.reach
  page.render ShoutOutBoosts::Panel.new(post: @shout_out, available_cents: @available_cents)
  page.render ShoutOutBoosts::History.new(boosts: @boosts, owner: true)
  page.copy_to_draft
end
