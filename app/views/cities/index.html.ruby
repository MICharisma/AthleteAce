output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Cities"
  concat browse_header "Cities"
  html.div(id: "cities") do
    @cities.each do |city|
      html.div(id: dom_id(city), class: "index-record") do
        concat display_name_with_lazy_logo city
        concat display_name_with_lazy_logo city.state, logo_attribute: :flag_url
        concat display_name_with_lazy_logo city.country, logo_attribute: :flag_url
        concat association_links city
        if city.teams.any?
          concat quiz_link(city, title: "Test your knowledge of teams in #{city.name}")
        end
      end
    end
  end
  concat browse_empty @cities, "Cities"
end
