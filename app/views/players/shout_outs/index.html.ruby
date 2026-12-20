title = "Shout-outs for #{@player.display_name}"
content_for :title, title

output_buffer << ResultsFrame.render_in(self) do |html|
  html.render PageHeading.new(title, eyebrow: "Feed") do |heading|
    heading.intro "Public, live posts for this player."
    heading.actions { heading.link_to "Player profile", player_path(@player, side: "feed"), class: "tool-button" }
  end
  html.div(class: "page-actions") { link_to "Write a shout-out draft", new_shout_out_draft_path(target_type: "Player", target_id: @player.id), class: "game-button" }
  if @posts.any?
    html.section("aria-label": "Player shout-outs", class: "shout-out-stream") do
      html.render ShoutOutStream.new(@posts)
      concat raw(@pagy.series_nav) if @pagy.pages > 1
    end
  else
    html.render RoundPanel.new("No live shout-outs yet.") do
      html.p { "Approved, funded shout-outs for #{@player.display_name} appear here." }
    end
  end
end
