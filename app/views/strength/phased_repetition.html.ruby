output_buffer << Phlex::HTML.render_in(self) do |html|
  if flash[:alert].present?
    html.div(class: "flash-message alert") { flash[:alert] }
  end
  html.div(class: "filter-indicators") do
    if @team_id.present?
      html.div(class: "filter-indicator") do
        html.div(class: "filter-badge") do
          html.span(class: "filter-label") { "Team:" }
          team = Team.find_by(id: @team_id)
          html.whitespace
          html.span(class: "filter-value") { team ? team.name : "Unknown Team" }
          # Create a hash of the current filter parameters, excluding team_id
          clear_params = {
            phase: @phase,
            sport_id: @sport_id,
            league_id: @league_id,
            include_inactive: @include_inactive
          }.compact # Remove nil values
          concat(link_to strength_phased_repetition_path(clear_params), class: "filter-clear", title: "Clear team filter" do
            html.svg(xmlns: "http://www.w3.org/2000/svg", width: "16", height: "16", viewBox: "0 0 24 24", fill: "none", stroke: "currentColor", "stroke-width": "2", "stroke-linecap": "round", "stroke-linejoin": "round") do |svg|
              svg.line(x1: "18", y1: "6", x2: "6", y2: "18")
              svg.line(x1: "6", y1: "6", x2: "18", y2: "18")
            end
          end)
        end
      end
    end
    if @sport_id.present?
      html.div(class: "filter-indicator") do
        html.div(class: "filter-badge") do
          html.span(class: "filter-label") { "Sport:" }
          sport = Sport.find_by(id: @sport_id)
          html.whitespace
          html.span(class: "filter-value") { sport ? sport.name : "Unknown Sport" }
          # Create a hash of the current filter parameters, excluding sport_id
          clear_params = {
            phase: @phase,
            team_id: @team_id,
            league_id: @league_id,
            include_inactive: @include_inactive
          }.compact # Remove nil values
          concat(link_to strength_phased_repetition_path(clear_params), class: "filter-clear", title: "Clear sport filter" do
            html.svg(xmlns: "http://www.w3.org/2000/svg", width: "16", height: "16", viewBox: "0 0 24 24", fill: "none", stroke: "currentColor", "stroke-width": "2", "stroke-linecap": "round", "stroke-linejoin": "round") do |svg|
              svg.line(x1: "18", y1: "6", x2: "6", y2: "18")
              svg.line(x1: "6", y1: "6", x2: "18", y2: "18")
            end
          end)
        end
      end
    end
  end
  html.div(class: "player-info", "data-controller": "name-pulse") do
    concat name_pulse_segments @current_player
    html.div(id: dom_id(@current_player, :is_on_the)) { @current_player.team&.territory.present? ? "is on the " : "is on " }
    html.div(id: dom_id(@current_player, :team_of)) { link_to_name(@current_player.team) }
  end
  html.div(class: "next-button-container") do
    # Create a hash of the current filter parameters
    filter_params = {
      phase: @phase
    }

    # Only add parameters that are present
    filter_params[:team_id] = @team_id if @team_id.present?
    filter_params[:sport_id] = @sport_id if @sport_id.present?
    filter_params[:league_id] = @league_id if @league_id.present?
    filter_params[:include_inactive] = @include_inactive if @include_inactive.present?
    concat(link_to strength_phased_repetition_path(filter_params),
      class: "next-button",
      data: { turbo_frame: "_top" } do
      html.span { "Next Player" }
      html.svg(xmlns: "http://www.w3.org/2000/svg", width: "24", height: "24", viewBox: "0 0 24 24", fill: "none", stroke: "currentColor", "stroke-width": "2", "stroke-linecap": "round", "stroke-linejoin": "round") do |svg|
        svg.path(d: "M5 12h14")
        svg.path(d: "m12 5 7 7-7 7")
      end
    end)
  end
end
