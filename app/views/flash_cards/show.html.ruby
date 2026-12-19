output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Flash Cards"
  html.div(class: "round-page flash-card-page", data: { controller: "flash-cards", flash_cards_delay_value: @setup.delay, action: "keydown@window->flash-cards#key" }) do
    html.header(class: "round-game-bar") do
      html.div do
        html.p(class: "eyebrow") { "Flash Cards" }
        html.p(class: "round-scope-summary") { @setup.scope_label }
      end
      html.div(class: "round-game-progress") do
        html.strong(data: { flash_cards_target: "counter" }) { "1 / #{@cards.size}" }
        html.whitespace
        html.span(class: "round-caption", data: { flash_cards_target: "pace" }) { @setup.delay.zero? ? "At your pace" : "#{@setup.delay}s per card" }
      end
    end
    html.progress(value: 1, max: @cards.size, aria: { label: "Cards seen" }, class: "round-progress", data: { flash_cards_target: "progress" })
    html.div(class: "flash-card-deck", aria: { live: "polite" }) do
      @cards.each_with_index do |card, index|
        player, team = card.values_at(:player, :team)
        html.section(class: "round-subject flash-card", hidden: index.positive?, data: { flash_cards_target: "card", step: @setup.delay.zero? ? 4 : 1 }) do
          concat round_player_portrait({ "subject_primary_color" => team.primary_color, "subject_secondary_color" => team.secondary_color, "subject_text_color" => team.text_color }, player)
          html.div(class: "round-subject-details") do
            html.p(class: "eyebrow") { "Listed for #{@setup.season.name}" } if @setup.season
            html.p(class: "flash-card-sentence") do
              concat(link_to player_path(player), class: "flash-card-player" do
                if player.first_name.present? && player.last_name.present?
                  html.span(class: "flash-card-given") { player.first_name }
                  html.whitespace
                  html.span(class: "flash-card-family") { player.last_name }
                else
                  html.span(class: "flash-card-given") { player.display_name }
                end
              end)
              html.whitespace
              html.span(class: "flash-card-team-phrase") do
                concat team.territory.present? ? "is on the" : "is on"
                html.whitespace
                html.span(class: "flash-card-team") do
                  concat round_team_badge team
                  html.strong { team.name }
                end
                if team_name_ambiguous?(team) && (context_label = team_context_label(team, style: :short)).present?
                  html.span(class: "round-caption") { "(#{context_label})" }
                end
              end
              html.whitespace
              html.span(class: "flash-card-position") { "(#{card[:position]})" } if card[:position]
            end
          end
        end
      end
      html.section(class: "round-panel flash-card-finish", hidden: true, data: { flash_cards_target: "finish" }) do
        concat icon "check", size: 36
        html.h1(class: "page-title") { "That’s the deck." }
        html.p { "#{pluralize @cards.size, 'player'} and their teams. Shuffle for a fresh draw or test yourself on these names." }
        html.div(class: "flash-card-finish-actions") do
          concat link_to "Shuffle again", flash_cards_path(@setup.scope_params.except("game_type")), class: "game-button", data: { flash_cards_target: "paceLink" }
          concat link_to "Quiz me on these", new_game_round_path(@setup.scope_params.except("game_type", "delay", "practice_filter").merge("game_type" => "player_team_match", "player_ids" => @cards.map { |card| card[:player].id })), class: "tool-button"
        end
      end
    end
    html.footer(class: "round-play-footer flash-card-controls") do
      html.button(type: "button", class: "tool-button", disabled: true, data: { flash_cards_target: "previous", action: "flash-cards#previous" }) { "Previous" }
      html.button(type: "button", class: "tool-button", hidden: @setup.delay.zero?, aria: { pressed: "false" }, data: { flash_cards_target: "pause", action: "flash-cards#toggle" }) { "Pause" }
      html.button(type: "button", class: "game-button", data: { flash_cards_target: "next", action: "flash-cards#next" }) do
        html.plain "Next"
        concat icon "arrow-right", size: 18
      end
      html.div(class: "flash-card-delays", role: "group", aria: { label: "Advance" }) do
        GameRoundSetup::DELAYS.each do |delay|
          html.button(type: "button", class: "flash-card-delay",
            aria: { pressed: (@setup.delay == delay).to_s, label: delay.zero? ? "Advance at your pace" : "Advance every #{delay} seconds" },
            data: { delay: delay, flash_cards_target: "delay", action: "flash-cards#changeDelay" }) { delay.zero? ? "Tap" : "#{delay}s" }
        end
      end
      concat link_to "Change setup", new_game_round_path(@setup.scope_params), class: "tool-link", data: { flash_cards_target: "paceLink" }
      html.whitespace
      html.span(class: "round-caption") { "← → to flip · Space to pause" }
    end
  end
end
