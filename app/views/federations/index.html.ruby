output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Federations"
  concat browse_header "Federations"
  html.div(id: "federations") do
    @federations.each do |federation|
      html.article(class: "catalog-record") do
        html.h2(class: "profile-section-title") { link_to federation.name, federation }
        html.p(class: "text-sm text-ink-3") { federation.abbreviation }
        html.p(class: "mt-3 text-ink-2") { federation.description }
        concat link_to "Show", federation, class: "tool-button mt-4"
      end
    end
  end
  concat browse_empty @federations, "Federations"
end
