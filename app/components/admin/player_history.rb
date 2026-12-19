# frozen_string_literal: true

class Admin::PlayerHistory < Admin::Page
  def initialize(player, tab:)
    @player = player
    @tab = tab
  end

  def player_links
    div(class: "page-actions") do
      link_to "Back to players", admin_catalog_records_path(kind: "players"), class: "tool-link"
      link_to "Edit profile data", edit_admin_catalog_record_path(@player, kind: "players"), class: "tool-link"
      link_to "Public player page", player_path(@player, side: "admin"), class: "tool-link"
    end
  end

  def profile
    heading @player.name, eyebrow: "Admin · Sports data · Player history" do
      p { @player.entity_code.presence || "No entity code" }
      p { "Current profile team: #{@player.team&.name || 'Unassigned'}" }
    end
    p(class: "round-caption") { "Contracts, team assignments, roster observations, transactions, and actual appearances are separate recorded facts. Missing records do not establish absence or eligibility. Unknown dates remain unknown." }
  end

  def tabs(counts)
    nav(class: "page-actions", aria: { label: "Player history" }) do
      counts.each do |tab, count|
        name = tab == :numbers ? "Number assignments" : tab.to_s.humanize
        link_to "#{name} (#{count})", admin_player_history_path(@player, tab: tab),
          class: "tool-button", aria: { current: @tab == tab.to_s ? "page" : nil }
      end
    end
  end

  def records(records, pagy)
    p(class: "round-caption") { "#{pluralize(pagy.count, 'record')} · Newest known dates first · Up to 25 per page" }
    render Admin::PlayerHistoryTable.new(@tab, records)
    if records.empty?
      label = @tab == "numbers" ? "number assignments" : @tab
      section(class: "round-panel") { h2 { "No recorded #{label}." } }
    end
    pagination pagy
  end
end
