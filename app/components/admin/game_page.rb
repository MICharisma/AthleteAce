# frozen_string_literal: true

class Admin::GamePage < Admin::ContestPage
  register_value_helper :venue_place
  register_value_helper :venue_basis_note

  def initialize(game)
    @game = game
  end

  def overview
    link_to "Back to games", admin_games_path, class: "tool-link"
    heading contest_display_name(@game), eyebrow: "Admin · Sports data · Game" do
      p { "#{@game.begin_date&.iso8601 || 'Date unknown'} · #{entity_code @game}" }
      p { @game.venue ? "#{venue_place @game.venue} · #{venue_basis_note @game}" : "Venue unknown" }
    end
  end

  def participants(contestants, memberships)
    render RoundPanel.new("Participants") do
      contestants.each do |entry|
        p { [ entry.campaign.name, entry.campaign.season.name, entry.side&.capitalize ].compact.join(" · ") }
      end
      p { "No recorded participants." } if contestants.empty?

      h2(class: "profile-section-title") { "Competitions" }
      render Admin::GameCompetitions.new(memberships)
      p { "No linked competitions." } if memberships.empty?
    end
  end

  def tabs(current)
    div(class: "page-actions") do
      tab "Appearances", admin_game_path(@game), current == "appearances"
      tab "Roster entries", admin_game_path(@game, tab: "rosters"), current == "rosters"
    end
  end

  def rosters(records)
    p(class: "round-caption") { "Only observations explicitly referencing this game's entity code and a participating campaign appear here. Same-day rosters and contracts alone do not establish game availability." }
    records.each do |roster|
      render RoundPanel.new("#{roster.campaign.name} · #{roster.kind.humanize}") do
        p do
          plain "Coverage: #{roster.coverage} · Effective: #{roster.effective_on&.iso8601 || 'Unknown'}"
          plain " · Observed: #{roster.observed_at&.utc&.iso8601 || 'Unknown'}"
        end
        p { entity_code roster }
      end
    end
  end

  def roster_entries(entries, pagy)
    count pagy, "recorded roster entry"
    records_table entries, pagy, "Player", "Team", "Jersey", "Status", "Recorded details", empty: "roster entries" do |entry|
      player entry, entry.roster.campaign
      td { entry.status.presence || "Unknown" }
      td { entry.details.to_json }
    end
  end

  def appearances(entries, pagy)
    count pagy, "recorded appearance"
    records_table entries, pagy, "Player", "Team", "Jersey", "Starter", "Recorded details", empty: "appearances" do |entry|
      player entry, entry.contestant.campaign
      td { entry.starter.nil? ? "Unknown" : entry.starter ? "Yes" : "No" }
      td { entry.statistics.to_json }
    end
  end

  private

  def count(pagy, noun)
    p(class: "round-caption") { "#{pluralize pagy.count, noun}. Missing records do not establish absence." }
  end

  def player(entry, campaign)
    td do
      link_to entry.player.name, admin_player_history_path(entry.player)
      p(class: "round-caption") { entity_code entry }
    end
    td { campaign.name }
    td { entry.jersey_number.presence || "Unknown" }
  end
end
