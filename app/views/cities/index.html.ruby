output_buffer << Browse::Listing.new("Cities").render_in(self) do |list|
  list.records "cities", @cities do |city|
    list.display_name_with_lazy_logo city
    list.flag city.state
    list.flag city.country
    list.association_links city
    list.team_quiz city
  end
end
