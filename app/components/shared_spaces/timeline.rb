# frozen_string_literal: true

class SharedSpaces::Timeline < ApplicationComponent
  register_output_helper :browse_header
  register_output_helper :shared_space_era_card
  register_output_helper :shared_space_jump_nav
  register_output_helper :shared_space_empty_state

  def initialize(space, manage_places_url)
    @space = space
    @manage_places_url = manage_places_url
  end

  def view_template
    div(class: "shared-space-page") { yield }
  end

  def heading
    browse_header t("shared_space.title"), eyebrow: t("shared_space.eyebrow") do
      if @manage_places_url.present?
        link_to @manage_places_url, class: "tool-button", target: "_blank", rel: "noopener" do
          span { t("shared_space.manage_in_rizz") }
          icon "arrow-up-right", size: 16
        end
      end
      link_to t("shared_space.saved_teams"), engagements.engagements_path, class: "tool-button"
      link_to t("shared_space.browse_all_teams"), teams_path, class: "tool-link"
    end
    p(class: "shared-space-subtitle") { t("shared_space.subtitle") }
  end

  def totals
    render Play::Scoreboard.new(t("shared_space.eyebrow"), classes: "shared-space-summary") do |board|
      board.score t("shared_space.stats.homes"), @space.home_eras.size, t("shared_space.stats.eras")
      board.score t("shared_space.stats.trips"), @space.trip_eras.size, t("shared_space.trips_heading")
      board.score t("shared_space.stats.local_teams"), @space.direct_team_count, t("shared_space.direct_teams_count", count: @space.direct_team_count)
    end
  end

  def jump_nav
    shared_space_jump_nav @space
  end

  def homes(summary)
    timeline "homes", "home", @space.home_eras, summary
  end

  def trips(summary)
    timeline "trips", "compass", @space.trip_eras, summary
  end

  def empty_state(state)
    shared_space_empty_state state, manage_url: @manage_places_url
  end

  private

  def timeline(kind, symbol, eras, summary)
    return if eras.empty?

    heading_id = "shared-space-#{kind}-heading"
    section(class: "shared-space-section", aria: { labelledby: heading_id }) do
      div(class: "shared-space-section-head") do
        icon symbol, size: 20
        h2(id: heading_id, class: "profile-section-title") { t("shared_space.#{kind}_heading") }
      end
      div(class: "shared-space-timeline") do
        eras.each { |era| shared_space_era_card era, summary: summary }
      end
    end
  end
end
