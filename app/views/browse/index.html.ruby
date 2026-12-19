output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Browse"
  html.render PageHeading.new("Browse", eyebrow: "Athlete Ace") do
    html.p(class: "round-intro") { "Explore players, teams, seasons, and quests." }
  end
  html.div(class: "shell-browse-groups") do
    @groups.each do |key, (title, resources)|
      html.section(id: "browse-#{key}", class: "round-panel") do
        html.h2(class: "profile-section-title") { title }
        html.div(class: "shell-browse-links") do
          resources.each do |resource|
            concat(link_to public_send("#{resource}_path"), class: "shell-browse-link" do
              concat icon_for_resource resource, size: 24
              concat resource.titleize
              concat icon "arrow-right", size: 16
            end)
          end
        end
      end
    end
  end
end
