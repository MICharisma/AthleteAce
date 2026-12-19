# frozen_string_literal: true

class Admin::PlayerHistoryTable < ApplicationComponent
  register_value_helper :contest_display_name

  def initialize(tab, records)
    @tab = tab
    @records = records
  end

  def view_template
    case @tab
    when "stints" then stints
    when "contracts" then contracts
    when "transactions" then transactions
    when "rosters" then rosters
    when "appearances" then appearances
    when "numbers" then numbers
    end
  end

  private

  def history_rows(*columns)
    render Admin::DataTable.new(*columns) do
      @records.each { |record| tr { yield record } }
    end
  end

  def stints
    p(class: "round-caption") { "Stints describe team assignments. An unknown end date is not proof of a current assignment or game availability." }
    history_rows("Team", "Start", "End", "Status", "Contract", "Linked transactions", "Recorded metadata") do |stint|
      team_cell stint
      date_range stint
      td { stint.status.presence || "Unknown" }
      td { linked_contract(stint.contract) }
      td do
        linked_transaction "Start", stint.start_transaction
        linked_transaction "End", stint.end_transaction
      end
      td { metadata(stint) }
    end
  end

  def contracts
    p(class: "round-caption") { "Organization contracts do not establish a team assignment or game availability. The optional legacy team is shown as recorded." }
    history_rows("Organization", "Start", "End", "Legacy team", "Recorded details") do |contract|
      td do
        plain contract.organization.name
        entity_code contract
      end
      date_range contract
      td { contract.team&.name || "Not set" }
      td { contract.details.to_json }
    end
  end

  def transactions
    p(class: "round-caption") { "Effective dates have day resolution. These records do not supply an exact event time or automatically change contracts and stints." }
    history_rows("Event", "Effective date", "From organization", "To organization", "From team", "To team", "Recorded metadata") do |entry|
      event = entry.event
      td do
        plain event.kind
        entry_codes event, entry, "event"
      end
      td { event.effective_on&.iso8601 || "Unknown" }
      td { entry.from_organization&.name || "Not set" }
      td { entry.to_organization&.name || "Not set" }
      td { entry.from_team&.name || "Not set" }
      td { entry.to_team&.name || "Not set" }
      td do
        metadata event
        details do
          summary { "Player entry details" }
          p { entry.details.to_json }
        end
      end
    end
  end

  def rosters
    p(class: "round-caption") { "Roster observations are not actual appearances. Coverage describes the observation, and an effective date can differ from the observation time." }
    history_rows("Campaign", "Effective date", "Observed at", "Roster", "Status", "Jersey", "Recorded metadata") do |entry|
      roster = entry.roster
      campaign_cell roster.campaign
      td { roster.effective_on&.iso8601 || "Unknown" }
      td { roster.observed_at&.utc&.iso8601 || "Unknown" }
      td do
        plain "#{roster.kind} · #{roster.coverage}"
        entry_codes roster, entry, "roster"
      end
      td { entry.status.presence || "Unknown" }
      td { entry.jersey_number.presence || "Unknown" }
      td do
        metadata roster
        metadata entry, "Player entry metadata"
      end
    end
  end

  def appearances
    history_rows("Game", "Date", "Campaign", "Jersey", "Starter", "Statistics", "Recorded metadata") do |appearance|
      game = appearance.contestant.contest
      td do
        link_to contest_display_name(game), admin_game_path(game)
        entity_code appearance
      end
      td { game.begin_date&.iso8601 || "Unknown" }
      campaign_cell appearance.contestant.campaign
      td { appearance.jersey_number.presence || "Unknown" }
      td { appearance.starter.nil? ? "Unknown" : appearance.starter ? "Yes" : "No" }
      td { appearance.statistics.to_json }
      td { metadata(appearance) }
    end
  end

  def numbers
    p(class: "round-caption") { "Number assignments belong to a player and team over an inclusive date range. Missing bounds are open-ended in this model. A number assignment does not establish team membership, availability, or an actual appearance." }
    history_rows("Team", "Number", "From", "Through", "Recorded metadata") do |assignment|
      team_cell assignment
      td { assignment.number }
      td { assignment.start_date&.iso8601 || "Open start" }
      td { assignment.end_date&.iso8601 || "Open end" }
      td { metadata(assignment) }
    end
  end

  def campaign_cell(campaign)
    td do
      plain campaign.name
      p(class: "round-caption") { campaign.season.name }
    end
  end

  def team_cell(record)
    td do
      plain record.team.name_on(record.start_date)
      entity_code record
    end
  end

  def date_range(record)
    td { record.start_date&.iso8601 || "Unknown" }
    td { record.end_date&.iso8601 || "Unknown" }
  end

  def entity_code(record)
    p(class: "round-caption") { record.entity_code.presence || "No entity code" }
  end

  def entry_codes(record, entry, kind)
    p(class: "round-caption") do
      "#{record.entity_code.presence || "No #{kind} code"} · #{entry.entity_code.presence || 'No entry code'}"
    end
  end

  def linked_contract(contract)
    return plain "Not linked" unless contract

    plain contract.organization.name
    p(class: "round-caption") { contract.entity_code.presence || "Contract ##{contract.id}" }
  end

  def linked_transaction(label, event)
    p do
      plain "#{label}: "
      if event
        plain "#{event.kind} · #{event.effective_on&.iso8601 || 'Date unknown'} · #{event.entity_code.presence || "Transaction ##{event.id}"}"
      else
        plain "Not linked"
      end
    end
  end

  def metadata(record, label = "Source and details")
    details do
      summary { label }
      p { "Source: #{record.source.to_json}" }
      p { "Details: #{record.details.to_json}" }
    end
  end
end
