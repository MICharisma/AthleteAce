output_buffer << Phlex::HTML.render_in(self) do |html|
  if people.empty?
    html.section(class: "round-panel") do
      html.p { empty }
    end
  else
    html.p(class: "round-caption") { pluralize @pagy.count, "person" }
    people.each do |person|
      html.section(class: "round-panel connection-person", id: (dom_id(person, :connections_for)).to_s) do
        html.h2(class: "profile-section-title") { link_to person.display_name, figure_path(person) }
        html.div(class: "connection-cards") do
          claims_by_person.fetch(person.id, []).each do |claim|
            concat render "figure_connections/#{card}", claim: claim
          end
        end
      end
    end
    concat raw(@pagy.series_nav) if @pagy.pages > 1
  end
end
