class Teams::Index < ResultsFrame
  include Phlex::Rails::Helpers::DOMID

  register_output_helper :browse_header
  register_output_helper :record_identity
  register_output_helper :entity_link
  register_output_helper :quiz_link
  register_value_helper :ace_signed_in?
  register_value_helper :tier_lists_draggable_data
  register_value_helper :selected_spectrums
  register_value_helper :default_spectrums
  register_value_helper :current_ace

  def heading(query, options)
    filters_open = query.conditions.any?
    div(class: "teams-header", data: { controller: "collapse" }) do
      browse_header "Teams" do
        if ace_signed_in?
          link_to shared_space_path, class: "tool-button" do
            icon "pin", size: 18
            span { "Shared space" }
          end
        end
        button(type: "button", class: "tool-button team-filters-toggle",
          aria: { label: t(".filter_teams"), expanded: filters_open.to_s, controls: "team-filters" },
          title: t(".filter_teams"), data: { action: "collapse#toggle" }) { icon("adjustments-horizontal", size: 20) }
        link_to new_game_round_path, class: "game-button" do
          icon "player-play", size: 20
          span { "Team Match" }
        end
      end
      if filters_open
        render Teams::Filters.new(options)
      else
        turbo_frame_tag "team-filters", class: "hidden", data: { collapse_target: "content", src: view_context.request.fullpath }
      end
    end
  end

  def sort_links(selected)
    div(class: "flex flex-col sm:flex-row justify-between items-start sm:items-center mb-4") do
      div(class: "mb-4 sm:mb-0") do
        div(class: "text-sm text-gray-600 mb-1") { "Sort by:" }
        div(class: "flex flex-wrap gap-2") do
          %w[mascot territory sport city].each do |sort|
            link_to sort.capitalize, results_path(sort: sort), class: "tool-link #{'font-bold' if selected == sort}"
          end
        end
      end
    end
  end

  def teams(records)
    @player_counts = Player.where(team_id: records.map(&:id)).group(:team_id).count
    @ratings = Ratings::Summary.new(records, ace: current_ace, catalog: default_spectrums, spectrums: selected_spectrums)
    div(id: "teams", class: "space-y-4") { records.each { |team| team_row team } }
  end

  def page_sizes(pagy, selected)
    div(class: "my-6 flex justify-center") { raw safe(pagy.series_nav) }
    div(class: "flex justify-center mt-2 mb-8") do
      div(class: "text-sm text-gray-600") do
        plain "Items per page:"
        [ 5, 10, 20, 50 ].each do |per_page|
          if selected.to_i == per_page || (selected.blank? && per_page == Pagy::OPTIONS[:limit])
            span(class: "font-bold px-2") { per_page }
          else
            link_to per_page, results_path(per_page: per_page), class: "text-blue-600 hover:underline px-2"
          end
        end
      end
    end
  end

  private

  def results_path(**changes)
    request = view_context.request
    query = request.query_parameters.except("page").merge(changes.stringify_keys)
    "#{request.path}?#{query.to_query}"
  end

  def team_row(team)
    div(id: dom_id(team), class: "index-record team-record", draggable: "true", data: tier_lists_draggable_data(team)) do
      div(class: "grid grid-cols-1 md:grid-cols-3 gap-4 items-center") do
        div(class: "team-info") do
          record_identity team
          div(class: "record-metadata") do
            entity_link team.stadium
            entity_link team.league
          end
        end
        render Ratings::SliderGroup.new(team, selected_spectrums, summary: @ratings)
        div(class: "team-links md:col-span-1 text-right flex flex-wrap items-center justify-end gap-3") do
          link_to pluralize(@player_counts.fetch(team.id, 0), "player"), [ team, :players ], class: "tool-link"
          quiz_link(team, title: "Test your knowledge about #{team.name}")
        end
      end
    end
  end
end
