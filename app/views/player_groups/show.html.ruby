output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @player_group.name
  concat(browse_header @player_group.name do
    concat link_to "Practice group", new_game_round_path(player_group_id: @player_group.id, game_type: "name_ciphers"), class: "game-button"
    concat link_to "Edit group", edit_player_group_path(@player_group), class: "tool-button" if admin_signed_in?
  end)
  html.p(class: "round-intro") { @player_group.description }
  html.p(class: "round-caption") do
    concat pluralize @player_group.players.count, "player"
    html.plain " · A group quest requires one correct answer for every member recorded when you adopt it."
  end
  concat link_to "Propose group achievement", new_achievement_path(target_type: "PlayerGroup", target_id: @player_group.id), class: "tool-button" if ace_signed_in?
  if @progress
    total = @player_group.players.count
    correct = @progress.correct_player_ids.size
    remaining = total - correct
    html.section(class: "round-panel group-learning", "aria-labelledby": "group-learning-title") do
      html.h2(id: "group-learning-title", class: "profile-section-title") { "Your group practice" }
      html.p do
        html.strong do
          concat correct
          html.plain " of "
          concat total
        end
        html.plain " answered correctly at least once"
      end
      if total.positive?
        html.progress(class: "round-progress", value: correct.to_s, max: total.to_s, "aria-label": "Group members answered correctly")
      end
      html.p(class: "round-caption") { "Current members · your all-time player answers. Quests track their adopted roster separately." }
      html.p(class: "round-caption") do
        concat @progress.names_known
        html.plain " names known · "
        concat t("roll_call.known")
      end
      if remaining.positive?
        concat link_to "Practice remaining #{remaining}", new_game_round_path(player_group_id: @player_group.id, game_type: "name_ciphers", practice_filter: "remaining"), class: "game-button"
      elsif total.positive?
        html.p { "Every current member has been answered correctly." }
      end
      if @progress.missed_player_ids.any?
        concat link_to "Practice misses", new_game_round_path(player_group_id: @player_group.id, game_type: "name_ciphers", practice_filter: "missed"), class: "tool-button"
      end
    end
  else
    html.p(class: "round-caption") do
      concat link_to "Sign in", new_ace_session_path, class: "tool-link"
      html.plain " to see your group practice progress."
    end
  end
  concat raw(@pagy.series_nav)
  if @players.empty?
    html.section(class: "round-panel") do
      html.h2 { "No players in this group" }
      html.p { "An admin or seed import can add members." }
    end
  else
    html.ul(class: "round-panel") do
      @players.each do |player|
        html.li do
          concat link_to player.display_name, player_path(player), class: "tool-link"
          if @progress
            html.span(class: "round-caption") { {unpracticed: "Not practiced", missed: "Needs practice", correct: "Answered correctly", known: "Known"}.fetch(@progress.player_status(player.id)) }
          end
        end
      end
    end
  end
end
