output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @league.name
  concat filtered_breadcrumb_nav(@filtered_breadcrumb) if @filtered_breadcrumb.present?
  concat(browse_header @league.name, avatar: entity_avatar(@league) do
    concat link_to "Practice", new_game_round_path(league_id: @league.id), class: "game-button"
  end)
  concat browse_metadata "Sport" => entity_link(@league.sport), "Jurisdiction" => entity_link(@league.jurisdiction)
  concat render_collection @league.conferences
  concat render_collection @league.divisions
  concat render_collection @teams, parent: @league, link_to_collection: true
  concat render_collection @league.players.by_name, parent: @league, link_to_collection: true, limit: 12, logo_attribute: :photo_url
  concat render_collection @league.seasons.newest_first
  concat render_collection @league.contests.competitions.distinct, title: "Competitions", parent: @league, link_to_collection: true, limit: 12
end
