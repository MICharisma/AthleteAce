output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, "Players"
  concat(browse_header "Players" do
    concat(link_to strength_path, class: "game-button" do
      concat icon "player-play", size: 20
      html.span { "Strength Training" }
    end)
  end)
  concat player_sort_links
  concat raw(@pagy.series_nav)
  concat(index_collection("players") do
    @players.each do |player|
      concat(index_record(player, "player-record") do
        concat(record_info_section do
          concat player_info_display(player)
          html.div(class: "entity-curation-bar entity-curation-bar--compact", data: { entity: player.model_name.singular }) { engagements_radial_bar_for player, summary: @engagement_summary, actor: current_ace }
        end)
        concat rating_slider_container(player, selected_spectrums)
        concat(record_stats_section do
          concat ratings_stats_display(player)
        end)
      end)
    end
  end)
  concat raw(@pagy.series_nav)
end
