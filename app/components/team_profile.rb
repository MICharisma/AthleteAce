class TeamProfile < ProfilePage
  include Phlex::Rails::Helpers::DOMID

  register_output_helper :entity_avatar
  register_output_helper :record_identity

  def initialize(team)
    @team = team
  end

  def masthead
    section(class: "round-panel team-masthead", draggable: "true", data: tier_lists_draggable_data(@team)) do
      div(class: "team-title") do
        entity_avatar @team
        h1(class: "page-title") { @team.name }
      end
      profile_chips [ @team.league, @team.division, @team.stadium, @team.current_organization ]
      div(class: "page-actions") do
        render Engagements::RadialMenu.new(record: @team, actor: current_ace)
        write_shout_out @team
        link_to "Practice this team", new_game_round_path(team_id: @team.id), class: "game-button"
      end
      link_to "Explore roster seasons", new_game_round_path(team_id: @team.id), class: "tool-link"
    end
  end

  def tabs(selected)
    navigation "Team sections", :tab, selected,
      "wall" => "Wall", "roster" => "Roster", "staff" => "Coaches, staff & broadcasters", "ratings" => "Ratings"
  end

  def wall(&)
    div(class: "team-wall-layout", &)
  end

  def shout_outs(posts, pagy, weekly_count, filter)
    section(aria: { label: "Team shout-out wall" }) do
      h2(class: "profile-section-title") { "#{pluralize(weekly_count, "live shout-out")} this week" }
      navigation "Wall filters", :wall_filter, filter, "all" => "All", "team" => "Team", "players" => "Players"
      render ShoutOutStream.new(posts)
      if posts.any?
        pagination pagy
      else
        section(class: "round-panel") do
          h2 { "No shout-outs here yet." }
          p { "Approved shout-outs for this team and its players appear here." }
        end
      end
    end
  end

  def most_shouted(players)
    aside(class: "round-panel") do
      h2(class: "profile-section-title") { "Most shouted players this week" }
      if players.any?
        ol(class: "wallet-history") do
          players.each do |name, count|
            li { "#{name} · #{pluralize(count, "shout-out")}" }
          end
        end
      else
        p { "No player shout-outs went live this week." }
      end
      link_to "How aces rate #{@team.name}", view_context.url_for(tab: "ratings", page: nil), class: "tool-link"
    end
  end

  def roster(players, pagy)
    section(id: dom_id(@team, :players_on), class: "round-panel") do
      h2(class: "profile-section-title") { "Players" }
      if players.any?
        ul(class: "play-game-grid") do
          players.each do |player|
            li(class: "index-record", draggable: "true", data: tier_lists_draggable_data(player)) { record_identity(player) }
          end
        end
        pagination pagy
      else
        p(class: "round-caption") { "No current-team player assignments recorded. Choose a roster season in round setup to use historical player lists." }
      end
    end
  end

  def ratings
    section(class: "round-panel") do
      h2(class: "profile-section-title") { "How aces rate #{@team.name}" }
      render Ratings::SliderGroup.new(@team, selected_spectrums)
    end
  end

  private

  def navigation(label, key, selected, links)
    nav(class: "history-tabs", aria: { label: label }) do
      links.each do |value, text|
        link_to text, view_context.url_for(key => value, page: nil), aria: { current: ("page" if selected == value) }
      end
    end
  end
end
