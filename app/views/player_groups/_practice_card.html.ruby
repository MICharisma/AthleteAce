output_buffer << Phlex::HTML.render_in(self) do |html|
  group = overview.fetch(:group)
  html.article(class: "play-panel group-practice-card", "aria-labelledby": "group-card-#{group.id}") do
    html.h3(id: "group-card-#{group.id}", class: "profile-section-title") { link_to group.name, player_group_path(group), class: "tool-link" }
    if overview.fetch(:total).positive?
      html.p do
        html.strong do
          concat overview.fetch(:correct)
          html.plain " of "
          concat overview.fetch(:total)
        end
        html.plain " answered correctly at least once"
      end
      html.progress(class: "round-progress", value: (overview.fetch(:correct)).to_s, max: (overview.fetch(:total)).to_s, "aria-label": "#{group.name}: members answered correctly")
      if overview.fetch(:remaining).positive?
        concat link_to "Practice remaining #{overview.fetch(:remaining)}", new_game_round_path(player_group_id: group.id, practice_filter: "remaining", game_type: "name_ciphers"), class: "game-button", aria: { label: "Practice remaining #{overview.fetch(:remaining)}: #{group.name}" }
      else
        html.p(class: "round-caption") { "Every current member answered correctly." }
        concat link_to "Practice group", new_game_round_path(player_group_id: group.id, game_type: "name_ciphers"), class: "game-button", aria: { label: "Practice group: #{group.name}" }
      end
      if overview.fetch(:missed).positive?
        html.p(class: "round-caption") do
          concat pluralize overview.fetch(:missed), "member"
          html.plain " with a missed latest answer."
        end
        concat link_to "Practice misses", new_game_round_path(player_group_id: group.id, practice_filter: "missed", game_type: "name_ciphers"), class: "tool-button", aria: { label: "Practice misses: #{group.name}" }
      end
    else
      html.p(class: "round-caption") { "No members yet." }
    end
  end
end
