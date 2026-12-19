output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @team.name
  concat filtered_breadcrumb_nav @filtered_breadcrumb if @filtered_breadcrumb.present?
  html.section(class: "round-panel team-masthead", draggable: "true", data: tier_lists_draggable_data(@team)) do
    html.div(class: "team-title") do
      concat entity_avatar @team
      html.h1(class: "page-title") { @team.name }
    end
    html.div(class: "profile-chips") do
      concat entity_link @team.league
      concat entity_link @team.division
      concat entity_link @team.stadium
      concat entity_link @team.current_organization
    end
    html.div(class: "page-actions") do
      concat engagements_radial_bar_for @team, actor: current_ace
      concat link_to "Write a shout-out draft", new_shout_out_draft_path(target_type: "Team", target_id: @team.id), class: "tool-button"
      concat link_to "Practice this team", new_game_round_path(team_id: @team.id), class: "game-button"
    end
    concat link_to "Explore roster seasons", new_game_round_path(team_id: @team.id), class: "tool-link"
  end
  html.nav(class: "history-tabs", "aria-label": "Team sections") do
    [ ["wall", "Wall"], ["roster", "Roster"], ["staff", "Coaches, staff & broadcasters"], ["ratings", "Ratings"] ].each do |tab, label|
      concat link_to label, url_for(tab: tab, page: nil), aria: { current: @tab == tab ? "page" : nil }
    end
  end
  if @tab == "wall"
    html.div(class: "team-wall-layout") do
      html.section("aria-label": "Team shout-out wall") do
        html.h2(class: "profile-section-title") do
          concat pluralize @weekly_count, "live shout-out"
          html.plain " this week"
        end
        html.nav(class: "history-tabs", "aria-label": "Wall filters") do
          [ ["all", "All"], ["team", "Team"], ["players", "Players"] ].each do |filter, label|
            concat link_to label, url_for(wall_filter: filter, page: nil), aria: { current: @wall_filter == filter ? "page" : nil }
          end
        end
        html.p(class: "round-caption") { "Newer posts and higher bids have a better chance of appearing first." }
        if @posts.any?
          concat render partial: "shout_outs/card", collection: @posts, as: :post, locals: { reactions: ShoutOutReactionSummary.new(posts: @posts, account: current_ace) }
          concat raw(@pagy.series_nav) if @pagy.pages > 1
        else
          html.section(class: "round-panel") do
            html.h2 { "No shout-outs here yet." }
            html.p { "Approved shout-outs for this team and its players appear here." }
          end
        end
      end
      html.aside(class: "round-panel") do
        html.h2(class: "profile-section-title") { "Most shouted players this week" }
        if @most_shouted.any?
          html.ol(class: "wallet-history") do
            @most_shouted.each do |name, count|
              html.li do
                concat name
                html.plain " · "
                concat pluralize count, "shout-out"
              end
            end
          end
        else
          html.p { "No player shout-outs went live this week." }
        end
        concat link_to "How aces rate #{@team.name}", url_for(tab: "ratings", page: nil), class: "tool-link"
      end
    end
  elsif @tab == "roster"
    html.section(id: (dom_id(@team, :players_on)).to_s, class: "round-panel") do
      html.h2(class: "profile-section-title") { "Players" }
      if @players.any?
        html.ul(class: "play-game-grid") do
          @players.each do |player|
            html.li(class: "index-record", draggable: "true", data: tier_lists_draggable_data(player)) { record_identity(player) }
          end
        end
        concat raw(@pagy.series_nav) if @pagy.pages > 1
      else
        html.p(class: "round-caption") { "No current-team player assignments recorded. Choose a roster season in round setup to use historical player lists." }
      end
    end
  elsif @tab == "staff"
    concat render "staff_tenures/list", staff_tenures: @staff_tenures
  else
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") do
        html.plain "How aces rate "
        concat @team.name
      end
      concat rating_slider_container @team, selected_spectrums
    end
  end
end
