output_buffer << Browse::Listing.new("Sports").render_in(self) do |list|
  list.records "sports", @sports do |sport|
    list.display_name_with_lazy_logo sport, logo_attribute: :icon_url
    list.count_link sport, :leagues
    list.count_link sport, :teams
    list.count_link sport, :players
  end
end
