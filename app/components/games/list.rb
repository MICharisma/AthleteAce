class Games::List < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith

  register_output_helper :entity_link

  def initialize(catalog, records:, pagy:, view:)
    @catalog = catalog
    @records = records
    @pagy = pagy
    @view = view
  end

  def view_template
    render PageHeading.new(title, eyebrow: "Games") do |heading|
      heading.intro summary
      heading.actions("page-actions") do
        link_to "← All seasons", games_path, class: "tool-button"
        link_to "Season details", season_path(@catalog.season), class: "tool-button" if @catalog.season
      end
    end
    filters
    views unless @catalog.player
    div(class: "games-page") do
      if @records.empty?
        p(class: "profile-empty") { empty_message }
      elsif @view == "players"
        players
      else
        render Games::Table.new(@records, @catalog.player_counts(@records))
      end
    end
    pagination @pagy
  end

  private

  def title
    [ @catalog.player&.display_name, @catalog.team&.name, @catalog.season&.name ].compact.join(" · ")
  end

  def summary
    return pluralize(@pagy.count, "recorded appearance") if @catalog.player
    return "#{pluralize(@pagy.count, "player")} recorded in #{pluralize(@catalog.recorded_games_count, "game")}" if @view == "players"

    "#{pluralize(@pagy.count, "game")} · Players recorded in #{@catalog.recorded_games_count}"
  end

  def empty_message
    @view == "players" ? "No players are recorded for these games yet." : "No games match these filters."
  end

  def filters
    form_with url: games_path, method: :get, class: "search-form", data: { controller: "autosubmit" } do |form|
      input type: "hidden", name: "view", value: @view if @view == "players"
      input type: "hidden", name: "player_id", value: @catalog.player.id if @catalog.player
      div(class: "team-filter-options") do
        div do
          form.label :season_id, "Season", class: "form-field-label"
          form.select :season_id, view_context.grouped_options_for_select(season_options, @catalog.season&.id), { include_blank: "All seasons" },
            class: "form-field-input", data: { action: "change->autosubmit#submit" }
        end
        if @catalog.teams.any?
          div do
            form.label :team_id, "Team", class: "form-field-label"
            form.select :team_id, view_context.options_for_select(@catalog.teams.map { [ it.name, it.id ] }, @catalog.team&.id), { include_blank: "All teams" },
              class: "form-field-input", data: { action: "change->autosubmit#submit" }
          end
        elsif @catalog.team
          input type: "hidden", name: "team_id", value: @catalog.team.id
        end
      end
      form.submit "Show games", name: nil, class: "tool-button"
    end
  end

  def season_options
    @catalog.seasons.map { |league, seasons| [ league.name, seasons.map { [ it.name, it.id ] } ] }
  end

  def views
    nav(class: "history-tabs", aria: { label: "Season records" }) do
      { "games" => "Games", "players" => "Players" }.each do |view, label|
        link_to label, games_path(**filter_params, view: (view if view == "players")), aria: { current: ("page" if view == @view) }
      end
    end
  end

  def players
    campaigns = @catalog.campaigns_for(@records)
    render Admin::DataTable.new("Player", "Teams", "Games", scope: "col", responsive: true) do
      @records.each do |player|
        tr do
          td(data: { label: "Player" }) { div { entity_link player } }
          td(data: { label: "Teams" }) { div { campaigns.fetch(player.id).map(&:name).uniq.join(", ") } }
          td(data: { label: "Games" }) do
            div { link_to pluralize(player.games_count, "game"), games_path(**filter_params, player_id: player.id), class: "game-link" }
          end
        end
      end
    end
  end

  def filter_params
    { season_id: @catalog.season&.id, team_id: @catalog.team&.id }.compact
  end
end
