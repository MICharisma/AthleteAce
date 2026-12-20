output_buffer << ResultsFrame.render_in(self) do |html|
  content_for :title, "Player groups"
  concat(browse_header "Player groups" do
    concat link_to "New group", new_player_group_path, class: "game-button" if admin_signed_in?
  end)
  concat raw(@pagy.series_nav)
  if @player_groups.empty?
    html.section(class: "round-panel") do
      html.h2 { "No player groups yet" }
      html.p { "Groups can be populated by seeds or added by an admin." }
    end
  elsif @group_overviews
    html.section("aria-labelledby": "group-overview-title") do
      html.h2(id: "group-overview-title", class: "profile-section-title") { "Your group practice" }
      html.p(class: "round-caption") { "Current members · your lifetime player answers." }
      html.div(class: "play-home-grid") do
        @group_overviews.each { |overview| html.render PlayerGroups::PracticeCard.new(overview) }
      end
    end
  else
    html.div(class: "shell-browse-links") do
      @player_groups.each do |group|
        concat link_to group.name, player_group_path(group), class: "shell-browse-link"
      end
    end
  end
end
