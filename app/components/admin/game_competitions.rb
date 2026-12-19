# frozen_string_literal: true

class Admin::GameCompetitions < ApplicationComponent
  register_value_helper :contest_display_name
  register_value_helper :competition_game_summary

  def initialize(memberships)
    @memberships = memberships
  end

  def view_template
    @memberships.each do |membership|
      p do
        link_to contest_display_name(membership.contest), admin_competition_path(membership.contest)
        plain " · #{competition_game_summary(membership)}"
      end
    end
  end
end
