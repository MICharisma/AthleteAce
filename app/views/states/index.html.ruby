output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "States"
  concat browse_header "States"
  html.div(id: "states") do
    @states.each do |state|
      html.div(id: dom_id(state), class: "index-record") do
        concat display_name_with_lazy_logo state, logo_attribute: :flag_url
        concat association_links state
        concat display_name_with_lazy_logo state.country, logo_attribute: :flag_url
        if state.teams.any?
          concat quiz_link(state, title: "Test your knowledge of teams in #{state.name}")
        end
      end
    end
  end
  concat browse_empty @states, "States"
end
