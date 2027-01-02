class PlayerProfile < ProfilePage
  register_output_helper :player_hero_portrait
  register_value_helper :player_display_name
  register_value_helper :player_status_line
  register_value_helper :default_spectrums

  def initialize(player)
    @player = player
  end

  def view_template
    div(class: "player-profile") { yield }
  end

  def breadcrumbs(path, filters)
    render Players::Breadcrumbs.new(@player, path:, filters:)
  end

  def identity
    header(class: "player-hero", draggable: "true", data: tier_lists_draggable_data(@player)) do
      player_hero_portrait @player
      div(class: "player-hero-details") do
        p(class: "eyebrow entity-kind", data: { entity: "player" }) { "Player" }
        h1(class: "page-title") { player_display_name(@player) }
        p(class: "player-status-line") { player_status_line(@player) }
        profile_actions @player do
          if @player.figure
            link_to "Career, connections and values", figure_path(@player.figure), class: "tool-link"
            render partial("figure_connections/preview", figure: @player.figure)
          end
        end
        if @player.team
          div(class: "page-actions") do
            link_to new_game_round_path(team_id: @player.team_id), class: "game-button" do
              icon "player-play", size: 20
              span { "Quiz: #{@player.team.name}" }
            end
          end
        end
      end
    end
  end

  def memory(stats)
    profile_section "memory", "Your memory" do
      if stats
        dl(class: "memory-stats") do
          memory_stat "Seen", stats[:seen]
          memory_stat "Right", stats[:accuracy]
          memory_stat "Last miss", stats[:last_miss]
          memory_stat "Quests", stats[:quests]
        end
        p(class: "profile-empty") { "You haven’t answered a question about #{player_display_name(@player)} yet." } if stats[:seen].zero?
      else
        p(class: "profile-empty") do
          link_to "Sign in", new_ace_session_path, class: "tool-link"
          plain " to track your practice with #{player_display_name(@player)}."
        end
      end
    end
  end

  def ratings
    profile_section "ratings", "Player Ratings", classes: "profile-section profile-ratings" do
      if default_spectrums.any?
        render Ratings::SliderGroup.new(@player, selected_spectrums)
        link_to "Missing a trait? Propose a spectrum", new_spectrum_path, class: "tool-link" if current_ace
      else
        p(class: "profile-empty") { "No rating spectrums have been created yet." }
      end
    end
  end

  def shout_outs(posts, count)
    section(class: "profile-section player-shout-outs", aria: { labelledby: "player-shout-outs-title" }) do
      div(class: "play-section-heading") do
        h2(id: "player-shout-outs-title", class: "profile-section-title") { "Shout-outs for #{player_display_name(@player)}" }
        link_to "All player shout-outs", player_shout_outs_path(@player), class: "tool-link"
      end
      p(class: "round-caption") { "#{pluralize(count, "live shout-out")} approved this week · UTC" }
      if posts.any?
        render ShoutOutStream.new(posts)
      else
        p(class: "profile-empty") { "No live shout-outs for this player yet." }
      end
    end
  end

  def related
    profile_section "related", "Related" do
      dl(class: "profile-related") do
        relationship "Plays for", @player.team
        relationship "Organization", @player.current_organization
        relationship "Sport", @player.sport
        relationship "Stadium", @player.team&.stadium
        relationship "Location", @player.team&.city, @player.team&.state
        relationship "Positions", *@player.observed_positions
      end
    end
  end

  def names(names)
    profile_section "names", "Names" do
      dl(class: "profile-related") do
        names.each do |label, texts|
          div do
            dt(class: "eyebrow") { t("players.name_labels.#{label}", count: texts.size) }
            dd { texts.join(", ") }
          end
        end
      end
    end
  end

  def seasons(seasons)
    profile_section("seasons", "Seasons") { profile_chips seasons }
  end

  def games(count)
    profile_section "games", "Games" do
      link_to "See #{pluralize(count, "recorded appearance")}", games_path(player_id: @player.id), class: "tool-link"
    end
  end

  def contact
    footer { link_to t("public_pages.contact.requests.link"), contact_path(anchor: "content-requests"), class: "tool-link" }
  end

  private

  def profile_section(key, title, classes: "profile-section")
    id = "player-#{key}-title"
    section(class: classes, aria: { labelledby: id }) do
      h2(id: id, class: "profile-section-title") { title }
      yield
    end
  end

  def memory_stat(label, value)
    div(class: "memory-stat") do
      dt(class: "eyebrow") { label }
      dd(class: "memory-value") { value }
    end
  end

  def relationship(label, *records)
    records.compact!
    return if records.empty?

    div do
      dt(class: "eyebrow") { label }
      dd(class: "profile-chips") { records.each { |record| entity_link record } }
    end
  end
end
