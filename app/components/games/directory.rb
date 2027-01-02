class Games::Directory < ApplicationComponent
  SHOWN = 10

  register_output_helper :browse_empty

  def initialize(catalog)
    @catalog = catalog
  end

  def view_template
    render PageHeading.new("Games", eyebrow: "Browse") do |heading|
      heading.intro "Choose a season to see its games and the players who appeared in them."
    end
    recent = @catalog.recent_games.to_a
    div(class: "games-page") do
      @catalog.seasons.each { |league, seasons| league_seasons league, seasons }
      if recent.any?
        section(class: "round-panel") do
          h2(class: "profile-section-title") { "Recent games" }
          render Games::Table.new(recent, @catalog.player_counts(recent))
        end
      end
      browse_empty recent, "Games" if @catalog.game_counts.empty?
    end
  end

  private

  def league_seasons(league, seasons)
    section(class: "round-panel") do
      h2(class: "profile-section-title") { league.name }
      season_links seasons.first(SHOWN)
      if seasons.size > SHOWN
        details(class: "older-seasons") do
          summary { "#{seasons.size - SHOWN} earlier seasons" }
          season_links seasons.drop(SHOWN)
        end
      end
    end
  end

  def season_links(seasons)
    div(class: "game-seasons") do
      seasons.each do |season|
        recorded = @catalog.recorded_counts.fetch(season.id, 0)
        link_to games_path(season_id: season.id), class: "game-season" do
          strong { season.label.presence || season.year.number.to_s }
          span(class: "round-caption") { pluralize(@catalog.game_counts.fetch(season.id), "game") }
          span(class: "round-caption") { recorded.zero? ? "No players recorded" : "Players in #{recorded}" }
        end
      end
    end
  end
end
