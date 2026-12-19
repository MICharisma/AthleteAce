output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Quests"
  html.div(class: "quest-browser") do
    html.render PageHeading.new("Quests", eyebrow: "Give your practice a purpose") do |title|
      title.intro "Find a roster, a rivalry, or a whole league to get to know."
      title.actions "page-actions" do
        title.link_to "Back to Play", strength_path, class: "tool-button"
        title.link_to "New quest", new_quest_path, class: "game-button" if ace_signed_in?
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
