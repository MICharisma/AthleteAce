output_buffer << Phlex::HTML.render_in(self) do |html|
  html.div(id: (dom_id achievement).to_s, class: "w-full sm:w-auto my-5 space-y-5") do
    concat moderation_notice(achievement)
    html.div do
      html.strong(class: "block font-medium mb-1") { "Name:" }
      concat achievement.name
    end
    html.div do
      html.strong(class: "block font-medium mb-1") { "Description:" }
      concat achievement.description
    end
    html.div do
      html.strong(class: "block font-medium mb-1") { "Quests:" }
      if achievement.quests.visible_to(current_ace).merge(Highlight.visible_to(current_ace)).any?
        html.ul(class: "list-disc ml-5") do
          achievement.quests.visible_to(current_ace).merge(Highlight.visible_to(current_ace)).each do |quest|
            html.li { link_to quest.name, quest, class: "text-accent-text hover:underline" }
          end
        end
      else
        html.span(class: "text-ink-3 italic") { "Not part of any quests" }
      end
    end
    html.div do
      html.strong(class: "block font-medium mb-1") { "Target:" }
      concat link_to_name achievement.target
    end
  end
end
