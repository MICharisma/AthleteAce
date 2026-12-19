# frozen_string_literal: true

class Admin::CompetitionPage < Admin::ContestPage
  def initialize(competition)
    @competition = competition
  end

  def overview
    link_to "Back to competitions", admin_competitions_path, class: "tool-link"
    heading contest_display_name(@competition), eyebrow: "Admin · Sports data · Competition" do
      p { "#{@competition.kind&.humanize.presence || 'Unspecified kind'} · #{entity_code @competition}" }
    end
  end

  def context_panel(entrants:, games:, titles:)
    section(class: "round-panel") do
      p { "Context: #{@competition.context.name}" }
      p { "Assigned season: #{@competition.season&.name || 'Not set'}" }
      p { "#{@competition.begin_date&.iso8601 || 'Unknown start'} · #{@competition.end_date&.iso8601 || 'Unknown end'}" }
      p { @competition.description } if @competition.description.present?
      p { "#{pluralize entrants, 'recorded entrant'} · #{pluralize games, 'linked game'} · #{pluralize titles, 'recorded title award'}" }
      link_to "View games", admin_games_path(competition_id: @competition.id), class: "tool-button"
    end
  end

  def format_rules
    rules = @competition.format_rules
    render RoundPanel.new("Format rules") do
      if rules.empty?
        p { "No recorded format rules." }
      else
        ul do
          rules.fetch("rounds", []).each do |round|
            li do
              plain round["name"].presence || round["key"].humanize
              plain " · Best of #{round['best_of']}" if round["best_of"]
            end
          end
        end
        details do
          summary { "All recorded rules" }
          div(class: "data-table") { pre { JSON.pretty_generate(rules) } }
        end
      end
    end
  end

  def tabs(current)
    div(class: "page-actions") do
      tab "Entrants", admin_competition_path(@competition), current == "entrants"
      tab "Title awards", admin_competition_path(@competition, tab: "titles"), current == "titles"
    end
    p(class: "round-caption") { "Entrants use their recorded campaigns and seasons. Titles appear only when an award record exists; standings and legacy champion fields do not create awards." }
  end

  def title_awards(records, pagy)
    records_table records, pagy, "Title", "Recipient", "Season", "Awarded on", empty: "title awards" do |award|
      td do
        plain award.name
        p(class: "round-caption") { "#{award.key} · #{entity_code award}" }
      end
      td { [ award.player&.display_name, award.winner&.campaign&.name ].compact.join(" · ") }
      td { (award.winner&.campaign&.season || @competition.season)&.name || "Unknown" }
      td { award.awarded_on&.iso8601 || "Unknown" }
    end
  end

  def entrants(records, pagy)
    records_table records, pagy, "Campaign", "Season", "Placing", "Wins", "Losses", empty: "entrants" do |entry|
      td do
        link_to entry.campaign.name, team_path(entry.campaign.team, side: "admin")
        p(class: "round-caption") { entity_code entry }
      end
      td { entry.campaign.season.name }
      td { entry.placing || "Unknown" }
      td { entry.wins || "Unknown" }
      td { entry.losses || "Unknown" }
    end
  end
end
