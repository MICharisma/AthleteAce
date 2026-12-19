class Admin::GamesTable < ApplicationComponent
  register_value_helper :contest_display_name
  register_value_helper :competition_game_summary

  def initialize(games, appearance_counts)
    @games = games
    @appearance_counts = appearance_counts
  end

  def view_template
    render Admin::DataTable.new("Game", "Date", "Teams and seasons", "Competitions", "Recorded appearances") do
      @games.each do |game|
        tr do
          td do
            link_to contest_display_name(game), admin_game_path(game)
            p(class: "round-caption") { game.entity_code.presence || "No entity code" }
          end
          td { game.begin_date&.iso8601 || "Unknown" }
          td { participants game.contestants }
          td { competitions game.competition_memberships }
          td { @appearance_counts.fetch(game.id, 0) }
        end
      end
    end
  end

  private

  def participants(entries)
    return plain "No recorded participants" if entries.empty?

    entries.sort_by(&:id).each do |entry|
      p { "#{entry.campaign.name} · #{entry.campaign.season.name}" }
    end
  end

  def competitions(memberships)
    return plain "Unlinked" if memberships.empty?

    memberships.sort_by(&:id).each do |membership|
      p do
        link_to contest_display_name(membership.contest), admin_competition_path(membership.contest)
        plain " · #{competition_game_summary(membership)}"
      end
    end
  end
end
