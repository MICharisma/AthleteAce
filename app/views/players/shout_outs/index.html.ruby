output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Shout-outs for #{@player.display_name}"
  html.header(class: "browse-header") do
    html.div do
      html.p(class: "eyebrow") { "Feed" }
      html.h1(class: "page-title") do
        html.plain "Shout-outs for "
        concat @player.display_name
      end
      html.p(class: "round-intro") { "Public, live posts for this player." }
    end
    concat link_to "Player profile", player_path(@player, side: "feed"), class: "tool-button"
  end
  html.div(class: "page-actions") { link_to "Write a shout-out draft", new_shout_out_draft_path(target_type: "Player", target_id: @player.id), class: "game-button" }
  if @posts.any?
    html.section("aria-label": "Player shout-outs", class: "shout-out-stream") do
      html.p(class: "round-caption") { "Newer posts and higher bids have a better chance of appearing first." }
      concat render partial: "shout_outs/card", collection: @posts, as: :post, locals: { reactions: ShoutOutReactionSummary.new(posts: @posts, account: current_ace) }
      concat raw(@pagy.series_nav) if @pagy.pages > 1
    end
  else
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") { "No live shout-outs yet." }
      html.p do
        html.plain "Approved, funded shout-outs for "
        concat @player.display_name
        html.plain " appear here."
      end
    end
  end
end
