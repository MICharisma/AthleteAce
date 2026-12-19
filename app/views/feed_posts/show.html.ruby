content_for :title, "Shout-out for #{@post.target_name}"

output_buffer << Feed::Page.new.render_in(self) do |page|
  page.heading("Shout-out") { page.back_to_feed }
  page.post_card @post
  page.render ShoutOutBoosts::Panel.new(post: @post, available_cents: @available_cents)
  page.render ShoutOutBoosts::History.new(boosts: @boosts, owner: false)
  page.link_to t("public_pages.contact.requests.link"), contact_path(anchor: "content-requests"), class: "tool-link"
end
