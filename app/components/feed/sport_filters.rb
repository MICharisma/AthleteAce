# frozen_string_literal: true

class Feed::SportFilters < ApplicationComponent
  def initialize(form, sports, leagues, sport:, league:)
    @form = form
    @sports = sports
    @leagues = leagues
    @sport = sport
    @league = league
  end

  def view_template
    select_filter :sport_id, @sports, @sport, t("feed.index.sport"), t("feed.index.all_sports")
    select_filter :league_id, @leagues, @league, t("feed.index.league"), t("feed.index.all_leagues")
  end

  private

  def select_filter(field, choices, selected, label, blank)
    div do
      @form.label field, label
      @form.collection_select field, choices, :id, :name, { include_blank: blank, selected: selected&.id }
    end
  end
end
