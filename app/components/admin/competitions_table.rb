class Admin::CompetitionsTable < ApplicationComponent
  register_value_helper :contest_display_name

  def initialize(competitions, entrants:, games:, titles:)
    @competitions = competitions
    @entrants = entrants
    @games = games
    @titles = titles
  end

  def view_template
    render Admin::DataTable.new("Competition", "Kind", "Dates", "Assigned season", "Entrants", "Games", "Title awards") do
      @competitions.each do |competition|
        tr do
          td do
            link_to contest_display_name(competition), admin_competition_path(competition)
            p(class: "round-caption") { competition.entity_code.presence || "No entity code" }
          end
          td { competition.kind&.humanize.presence || "Unspecified" }
          td { "#{competition.begin_date&.iso8601 || 'Unknown start'} · #{competition.end_date&.iso8601 || 'Unknown end'}" }
          td { competition.season&.name || "Not set" }
          td { @entrants.fetch(competition.id, 0) }
          td { @games.fetch(competition.id, 0) }
          td { @titles.fetch(competition.id, 0) }
        end
      end
    end
  end
end
