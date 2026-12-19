output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, player_display_name(@player)
  html.div(class: "player-profile") do
    concat render "filtered_show"
    html.header(class: "player-hero", draggable: "true", data: tier_lists_draggable_data(@player)) do
      concat player_hero_portrait @player
      html.div(class: "player-hero-details") do
        html.p(class: "eyebrow entity-kind", data: { entity: "player" }) { "Player" }
        html.h1(class: "page-title") { player_display_name(@player) }
        html.p(class: "player-status-line") { player_status_line(@player) }
        concat engagements_radial_bar_for @player, actor: current_ace
        if @player.figure
          concat link_to "Career, connections and values", figure_path(@player.figure), class: "tool-link"
          concat render "figure_connections/preview", figure: @player.figure
        end
        concat link_to "Write a shout-out draft", new_shout_out_draft_path(target_type: "Player", target_id: @player.id), class: "tool-button"
        if @player.team
          html.div(class: "page-actions") do
            concat(link_to new_game_round_path(team_id: @player.team_id), class: "game-button" do
              concat icon "player-play", size: 20
              html.span { "Quiz: #{@player.team.name}" }
            end)
          end
        end
      end
    end
    html.section(class: "profile-section", aria: { labelledby: "player-memory-title" }) do
      html.h2(id: "player-memory-title", class: "profile-section-title") { "Your memory" }
      if @memory_stats
        html.dl(class: "memory-stats") do
          { "Seen" => @memory_stats[:seen], "Right" => @memory_stats[:accuracy], "Last miss" => @memory_stats[:last_miss], "Quests" => @memory_stats[:quests] }.each do |label, value|
            html.div(class: "memory-stat") do
              html.dt(class: "eyebrow") { label }
              html.dd(class: "memory-value") { value }
            end
          end
        end
        if @memory_stats[:seen].zero?
          html.p(class: "profile-empty") { "You haven’t answered a question about #{player_display_name(@player)} yet." }
        end
      else
        html.p(class: "profile-empty") do
          concat link_to "Sign in", new_ace_session_path, class: "tool-link"
          concat " to track your practice with #{player_display_name(@player)}."
        end
      end
    end
    html.section(class: "profile-section profile-ratings", aria: { labelledby: "player-ratings-title" }) do
      html.h2(id: "player-ratings-title", class: "profile-section-title") { "Player Ratings" }
      if default_spectrums.any?
        concat rating_slider_container @player, selected_spectrums
        concat link_to "Missing a trait? Propose a spectrum", new_spectrum_path, class: "tool-link" if current_ace
      else
        html.p(class: "profile-empty") { "No rating spectrums have been created yet." }
      end
    end
    html.section(class: "profile-section player-shout-outs", "aria-labelledby": "player-shout-outs-title") do
      html.div(class: "play-section-heading") do
        html.h2(id: "player-shout-outs-title", class: "profile-section-title") do
          html.plain "Shout-outs for "
          concat player_display_name(@player)
        end
        concat link_to "All player shout-outs", player_shout_outs_path(@player), class: "tool-link"
      end
      html.p(class: "round-caption") do
        concat pluralize @weekly_shout_out_count, "live shout-out"
        html.plain " approved this week · UTC"
      end
      if @shout_outs.any?
        html.p(class: "round-caption") { "Newer posts and higher bids have a better chance of appearing first." }
        concat render partial: "shout_outs/card", collection: @shout_outs, as: :post, locals: { reactions: ShoutOutReactionSummary.new(posts: @shout_outs, account: current_ace) }
      else
        html.p(class: "profile-empty") { "No live shout-outs for this player yet." }
      end
    end
    html.section(class: "profile-section", aria: { labelledby: "player-related-title" }) do
      html.h2(id: "player-related-title", class: "profile-section-title") { "Related" }
      html.dl(class: "profile-related") do
        {
            "Plays for" => [@player.team], "Organization" => [@player.current_organization],
            "Sport" => [@player.sport], "Stadium" => [@player.team&.stadium],
            "Location" => [@player.team&.city, @player.team&.state], "Positions" => @player.observed_positions
          }.each do |label, records|
          if records.compact.any?
            html.div do
              html.dt(class: "eyebrow") { label }
              html.dd(class: "profile-chips") { safe_join(records.compact.map { |record| entity_link record }) }
            end
          end
        end
      end
    end
    if @seasons.any?
      html.section(class: "profile-section", aria: { labelledby: "player-seasons-title" }) do
        html.h2(id: "player-seasons-title", class: "profile-section-title") { "Seasons" }
        html.div(class: "profile-chips") { safe_join(@seasons.map { |season| entity_link season }) }
      end
    end
    html.footer { link_to(t("public_pages.contact.requests.link"), contact_path(anchor: "content-requests"), class: "tool-link") }
  end
end
