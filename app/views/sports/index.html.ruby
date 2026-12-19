output_buffer << Browse::Listing.new("Sports").render_in(self) do |list|
  list.records "sports", @sports do |sport|
    list.display_name_with_lazy_logo sport, logo_attribute: :icon_url
    list.link_to pluralize(sport.leagues.count, "league"), [sport, :leagues]
    list.link_to pluralize(sport.teams.count, "team"), [sport, :teams]
    list.link_to pluralize(sport.players.count, "player"), [sport, :players]
  end
end
