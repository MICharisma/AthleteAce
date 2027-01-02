class Games::Table < ApplicationComponent
  register_value_helper :contest_display_name

  def initialize(games, player_counts)
    @games = games
    @player_counts = player_counts
  end

  def view_template
    render Admin::DataTable.new("Game", "Date", "Teams", "Venue", "Players", scope: "col", responsive: true) do
      @games.each do |game|
        tr do
          cell("Game") { link_to contest_display_name(game), game_path(game), class: "game-link" }
          cell("Date") { game.begin_date&.strftime("%a, %b %-d, %Y") || "Not recorded" }
          cell("Teams") { teams game }
          cell("Venue") { game.stadium ? link_to(game.stadium.name, stadium_path(game.stadium)) : plain("Not recorded") }
          cell("Players") { @player_counts[game.id]&.to_s || "None recorded" }
        end
      end
    end
  end

  private

  def cell(label)
    td(data: { label: label }) { div { yield } }
  end

  def teams(game)
    return plain pluralize(game.contestants.size, "team") if game.contestants.size > 2

    sides = [ game.away_entry, game.home_entry ].compact
    names = (sides.size == 2 ? sides : game.contestants).map { it.campaign.name }
    plain names.join(sides.size == 2 && !game.neutral_site? ? " at " : " vs ").presence || "Not recorded"
  end
end
