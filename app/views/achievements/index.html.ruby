output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Achievements"
  html.div(class: "w-full") do
    if notice.present?
      html.p(class: "py-2 px-3 bg-green-50 mb-5 text-green-500 font-medium rounded-md inline-block", id: "notice") { notice }
    end
    concat(browse_header "Achievements" do
      concat link_to "New achievement", new_achievement_path, class: "tool-button"
    end)
    html.div(id: "achievements", class: "min-w-full divide-y divide-line space-y-5") do
      if @achievements.any?
        @achievements.each do |achievement|
          html.div(class: "catalog-record achievement-catalog-record", **draggable_listable_attrs(achievement, data: { entity: "achievement" })) do
            concat render achievement
            concat curation_bar_for achievement, summary: @engagement_summary
            html.div(class: "w-full sm:w-auto flex flex-col sm:flex-row space-x-2 space-y-2 mt-4") do
              concat link_to "Show", achievement, class: "w-full sm:w-auto text-center rounded-md px-3.5 py-2.5 bg-surface-2 hover:bg-surface-2 inline-block font-medium"
              concat link_to "Add to Quest", new_highlight_path(achievement_id: achievement.id), class: "w-full sm:w-auto text-center rounded-md px-3.5 py-2.5 bg-accent text-on-accent hover:opacity-90 inline-block font-medium"
            end
          end
        end
      else
        concat browse_empty @achievements, "Achievements"
      end
    end
  end
end
