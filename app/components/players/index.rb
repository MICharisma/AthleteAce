# frozen_string_literal: true

class Players::Index < ApplicationComponent
  register_output_helper :browse_header
  register_output_helper :player_sort_links
  register_output_helper :index_record
  register_output_helper :player_info_display
  register_output_helper :engagements_radial_bar_for
  register_output_helper :ratings_stats_display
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
        player_info_display player
        div(class: "entity-curation-bar entity-curation-bar--compact", data: { entity: player.model_name.singular }) do
          engagements_radial_bar_for player, summary: engagements, actor: current_ace
        end
      end
      render Ratings::SliderGroup.new(player, selected_spectrums)
      div(class: "record-stats") { ratings_stats_display player }
    end
  end
end
