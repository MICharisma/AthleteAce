output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Browse"
  html.header(class: "browse-header") do
    html.div do
      html.p(class: "eyebrow") { "Athlete Ace" }
      html.h1(class: "page-title") { "Browse" }
      html.p(class: "round-intro") { "Explore players, teams, seasons, and quests." }
    end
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
