# frozen_string_literal: true

class Players::Index < ApplicationComponent
  register_output_helper :browse_header
  register_output_helper :player_sort_links
  register_output_helper :index_record
  register_output_helper :player_info_display
  register_value_helper :default_spectrums
  register_value_helper :current_ace
  register_value_helper :selected_spectrums

  def view_template
    yield self
  end

  def heading
    browse_header "Players" do
      link_to strength_path, class: "game-button" do
        icon "player-play", size: 20
        span { "Strength Training" }
      end
    end
  end

  def players(records, pagy, engagements)
    @positions = Players::PrimaryPositions.for records
    @ratings = Ratings::Summary.new(records, ace: current_ace, catalog: default_spectrums)
    raw safe(pagy.series_nav)
    div(id: "players", class: "index-collection") do
      records.each { |player| player_row player, engagements }
    end
    raw safe(pagy.series_nav)
  end

  private

  def player_row(player, engagements)
    index_record player, "player-record" do
      div(class: "record-info") do
        player_info_display player, @positions[player.id]
        div(class: "entity-curation-bar entity-curation-bar--compact", data: { entity: player.model_name.singular }) do
          render Engagements::RadialMenu.new(record: player, summary: engagements, actor: current_ace)
        end
      end
      render Ratings::SliderGroup.new(player, selected_spectrums, summary: @ratings)
      div(class: "record-stats") { rating_stats player }
    end
  end

  def rating_stats(player)
    totals = @ratings.totals_for(player).values
    if totals.empty?
      div(class: "record-stats-empty") { "No ratings yet" }
    else
      div(class: "record-stats-count") do
        span(class: "record-stats-count-value") { pluralize(totals.sum(&:count), "rating") }
      end
      totals.first(3).each do |total|
        div(class: "record-stats-detail") { "#{total.spectrum.name}: #{total.percentage}%" }
      end
    end
  end
end
