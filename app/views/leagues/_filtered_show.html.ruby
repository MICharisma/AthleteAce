output_buffer << Phlex::HTML.render_in(self) do |html|
  concat filtered_show_header @league, @filtered_breadcrumb, { container_class: "show-header league-header" }
  html.div(class: "league-metadata") do
    if @league.sport
      html.div(class: "metadata-tag") do
        html.span(class: "tag-label") { "Sport:" }
        concat link_to @league.sport.name, sport_path(@league.sport), class: "tag-value"
      end
    end
    if @league.country.present?
      html.div(class: "metadata-tag") do
        html.span(class: "tag-label") { "Country:" }
        concat link_to @league.country.name, country_path(@league.country), class: "tag-value"
      end
    end
    if @league.teams.any?
      html.div(class: "metadata-tag") do
        html.span(class: "tag-label") { "Teams:" }
        concat @league.teams.count
      end
    end
  end
end
