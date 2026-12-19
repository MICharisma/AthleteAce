output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Organization Affiliations"
  html.div(class: "w-full space-y-6") do
    concat(browse_header "Organization Affiliations" do
      html.span(class: "text-sm text-ink-3") { pluralize(@organization_affiliations.size, "affiliation") }
    end)
    concat browse_empty @organization_affiliations, "Organization Affiliations"
    html.div(class: "space-y-3") do
      @organization_affiliations.each do |affiliation|
        concat(link_to organization_affiliation_path(affiliation), class: "block rounded-card border border-line bg-surface px-5 py-4  transition  hover:border-line-2" do
          html.div(class: "flex flex-col gap-3 md:flex-row md:items-center md:justify-between") do
            html.div do
              html.p(class: "text-lg font-semibold text-ink") { affiliation.team.name }
              html.p(class: "text-sm text-ink-2") do
                concat affiliation.organization.name
                if affiliation.team.league.present?
                  html.plain "• "
                  concat affiliation.team.league.name
                end
              end
            end
            html.div(class: "text-sm text-ink-3 md:text-right") do
              html.div { affiliation.start_date&.strftime("%Y-%m-%d") || "Unknown start" }
              html.div { affiliation.end_date&.strftime("%Y-%m-%d") || "Present" }
            end
          end
        end)
      end
    end
  end
end
