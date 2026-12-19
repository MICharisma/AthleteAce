output_buffer << Phlex::HTML.render_in(self) do |html|
  concat filtered_show_header @team, @filtered_breadcrumb, { container_class: "show-header team-header" }
  html.div(class: "team-metadata") do
    if @team.league
      html.div(class: "metadata-tag") do
        html.span(class: "tag-label") { "League:" }
        concat link_to @team.league.name, league_path(@team.league), class: "tag-value"
      end
    end
    if @team.division.present?
      html.div(class: "metadata-tag") do
        html.span(class: "tag-label") { "Division:" }
        concat link_to @team.division.name, division_path(@team.division), class: "tag-value"
      end
    end
    if @team.conference.present?
      html.div(class: "metadata-tag") do
        html.span(class: "tag-label") { "Conference:" }
        concat link_to @team.conference.name, conference_path(@team.conference), class: "tag-value"
      end
    end
    if @team.current_organization.present?
      html.div(class: "metadata-tag") do
        html.span(class: "tag-label") { "Organization:" }
        concat link_to @team.current_organization.name, organization_path(@team.current_organization), class: "tag-value"
      end
    end
  end
end
