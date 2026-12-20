module PlayerProfileHelper
  def player_hero_portrait(player)
    team = player.team
    style = team_palette_style(team&.primary_color, team&.text_color, team&.secondary_color, prefix: "jersey")
    number = JerseyNumberLookup.new(player: player, team: team).call
    tag.div class: "profile-portrait", style: style, data: { controller: "entity-image" } do
      fallback = tag.div class: "profile-jersey", data: { entity_image_target: "fallback" }, aria: { hidden: true } do
        jersey_portrait_fallback(player_display_name(player), number&.number)
      end
      photo = if player_portrait_url(player).present?
        tag.img src: player_portrait_url(player), alt: "", class: "profile-photo hidden",
          data: { entity_image_target: "image", action: "load->entity-image#loaded error->entity-image#failed" }
      end
      safe_join [ fallback, photo ].compact
    end
  end

  def player_status_line(player)
    items = [ player.primary_position&.name || player.current_position.presence ]
    items << (player.active? ? "Active" : "Inactive") unless player.active.nil?
    items << "Since #{player.debut_year}" if player.debut_year.present?
    safe_join items.compact, " · "
  end
end
