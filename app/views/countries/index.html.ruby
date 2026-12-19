output_buffer << Browse::Listing.new("Countries").render_in(self) do |list|
  list.records "countries", @countries do |country|
    list.flag country
    list.association_links country
  end
end
