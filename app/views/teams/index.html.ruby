output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Teams"
  filters_open = @q.conditions.any?
  html.div(class: "teams-header", data: { controller: "collapse" }) do
    concat(browse_header "Teams" do
      if ace_signed_in?
        concat(link_to shared_space_path, class: "tool-button" do
          concat icon "pin", size: 18
          html.span { "Shared space" }
        end)
      end
      html.button(type: "button", class: "tool-button team-filters-toggle",
        aria: { label: t(".filter_teams"), expanded: filters_open.to_s, controls: "team-filters" },
        title: t(".filter_teams"), data: { action: "collapse#toggle" }) { icon("adjustments-horizontal", size: 20) }
      concat(link_to new_game_round_path, class: "game-button" do
        concat icon "player-play", size: 20
        html.span { "Team Match" }
      end)
    end)
    html.div(id: "team-filters", class: ("hidden" unless filters_open),
      data: { collapse_target: "content" }) { team_search_form(@q) }
  end
  html.div(class: "flex flex-col sm:flex-row justify-between items-start sm:items-center mb-4") do
    html.div(class: "mb-4 sm:mb-0") do
      html.div(class: "text-sm text-gray-600 mb-1") { "Sort by:" }
      html.div(class: "flex flex-wrap gap-2") do
        concat link_to "Mascot", teams_path(sort: "mascot"), class: "tool-link #{params[:sort] == 'mascot' ? 'font-bold' : ''}"
        concat link_to "Territory", teams_path(sort: "territory"), class: "tool-link #{params[:sort] == 'territory' ? 'font-bold' : ''}"
        concat link_to "Sport", teams_path(sort: "sport"), class: "tool-link #{params[:sort] == 'sport' ? 'font-bold' : ''}"
        concat link_to "City", teams_path(sort: "city"), class: "tool-link #{params[:sort] == 'city' ? 'font-bold' : ''}"
      end
    end
  end
  html.div(id: "teams", class: "space-y-4") do
    @teams.each do |team|
      html.div(id: dom_id(team), class: "index-record team-record", draggable: "true", data: tier_lists_draggable_data(team)) do
        html.div(class: "grid grid-cols-1 md:grid-cols-3 gap-4 items-center") do
          html.div(class: "team-info") do
            concat record_identity team
            html.div(class: "record-metadata") do
              concat entity_link team.stadium
              concat entity_link team.league
            end
          end
          concat rating_slider_container(team, selected_spectrums)
          html.div(class: "team-links md:col-span-1 text-right flex flex-wrap items-center justify-end gap-3") do
            concat link_to pluralize(team.players.count, "player"), [team, :players], class: "tool-link"
            concat quiz_link(team, title: "Test your knowledge about #{team.name}")
          end
        end
      end
    end
  end
  if @pagy.pages > 1
    html.div(class: "my-6 flex justify-center") { raw(@pagy.series_nav) }
    html.div(class: "flex justify-center mt-2 mb-8") do
      html.div(class: "text-sm text-gray-600") do
        html.plain "Items per page:"
        [5, 10, 20, 50].each do |per_page|
          if params[:per_page].to_i == per_page || (params[:per_page].blank? && per_page == Pagy::OPTIONS[:limit])
            html.span(class: "font-bold px-2") { per_page }
          else
            concat link_to per_page, teams_path(per_page: per_page), class: "text-blue-600 hover:underline px-2"
          end
        end
      end
    end
  end
end
