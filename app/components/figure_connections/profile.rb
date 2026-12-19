# frozen_string_literal: true

class FigureConnections::Profile < ApplicationComponent
  def heading(figure)
    section(class: "round-panel") do
      h1(class: "page-title") { figure.display_name }
      figure.players.includes(:sport).each do |player|
        link_to [ "Athletic profile", player.sport&.name ].compact.join(": "), player_path(player), class: "tool-link"
      end
      render partial("figure_connections/catalog_notice")
    end
  end

  def claims(anchor, title, records)
    return if records.empty?

    section(class: "round-panel", id: anchor, aria: { labelledby: "#{anchor}-title" }) do
      h2(id: "#{anchor}-title", class: "profile-section-title") { title }
      div(class: "connection-cards") do
        records.each { |claim| render FigureConnections::Card.new(claim) }
      end
    end
  end
end
