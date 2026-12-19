output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Quests"
  html.div(class: "quest-browser") do
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Give your practice a purpose" }
        html.h1(class: "page-title") { "Quests" }
        html.p(class: "round-intro") { "Find a roster, a rivalry, or a whole league to get to know." }
      end
      html.div(class: "page-actions") do
        concat link_to "Back to Play", strength_path, class: "tool-button"
        concat link_to "New quest", new_quest_path, class: "game-button" if ace_signed_in?
      end
    end
    html.div(id: "quests", class: "quest-grid") do
      if @quests.any?
        concat render @quests
      else
        html.section(class: "play-panel play-empty quest-empty") do
          concat icon "script", size: 40
          html.h2 { "No quests yet" }
          html.p { "There is still plenty to practice. Pick a game and start a round." }
          concat link_to "Pick a round", new_game_round_path, class: "game-button"
        end
      end
    end
  end
end
