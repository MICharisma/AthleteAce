output_buffer << Browse::Listing.new("Stadia").render_in(self) do |list|
  list.records "stadiums", @stadiums do |stadium|
    list.display_name_with_lazy_logo stadium
    list.link_to_name stadium.city
    list.flag stadium.state
    list.flag stadium.country
    list.association_links stadium
  end
end
