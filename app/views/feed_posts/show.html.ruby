output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Shout-out for #{@post.target_name}"
  concat(browse_header "Shout-out", eyebrow: "Feed" do
    concat link_to "Back to Feed", feed_path, class: "tool-button"
  end)
  concat render "shout_outs/card", post: @post
  concat render "shout_out_boosts/panel", post: @post, available_cents: @available_cents
  concat render "shout_out_boosts/history", boosts: @boosts, owner: false
  concat link_to t("public_pages.contact.requests.link"), contact_path(anchor: "content-requests"), class: "tool-link"
end
